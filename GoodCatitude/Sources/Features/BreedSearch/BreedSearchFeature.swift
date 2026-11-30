//
//  BreedSearchFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct BreedSearchFeature {
	@Dependency(\.breedAPIService) var breedAPIService
	@Dependency(\.breedStorageService) var breedStorageService
	@Dependency(\.favoritesClient) var favoritesClient
	@Dependency(\.continuousClock) var clock

	enum Loading: Equatable {
		case page
		case search
	}

	struct Pagination: Equatable {
		enum Source: Equatable {
			case remote
			case local
		}

		var page = 0
		var limit = 12
		var prefetchThreshold = 6
		var hasMorePages = true
		var source: Source = .remote
	}

	@ObservableState
	struct State: Equatable {
		var breeds: [CatBreed] = []
		var favoriteIds: Set<String> = []
		var searchQuery = ""
		var pagination = Pagination()
		var loading: Loading?
		var path = StackState<Path.State>()
		@Presents var alert: AlertState<Action.AlertAction>?

		var canLoadNextPage: Bool {
			pagination.hasMorePages && loading == nil
		}

		func shouldLoadNextPage(afterBreedAppeared id: String) -> Bool {
			searchQuery.isEmpty
				&& canLoadNextPage
				&& breeds.suffix(pagination.prefetchThreshold).contains { $0.id == id }
		}
	}

	enum Action: ViewAction, BindableAction, Equatable {
		enum ViewAction: Equatable {
			case task
			case onAppear
			case reload
			case breedAppeared(id: String)
			case favoriteTapped(id: String, isFavorite: Bool)
			case breedTapped(id: String)
		}

		enum InternalAction: Equatable {
			case searchQueryDebounced
			case pageLoaded([CatBreed])
			case pageFailed(FailureType)
			case searchLoaded([CatBreed])
			case searchFailed(query: String, FailureType)
			case favoritesChanged(Set<String>)
			case favoriteFailed(FailureType)
		}

		enum AlertAction: Equatable {}

		case view(ViewAction)
		case `internal`(InternalAction)
		case alert(PresentationAction<AlertAction>)
		case path(StackActionOf<Path>)
		case binding(BindingAction<State>)
	}

	@Reducer
	enum Path {
		case details(BreedDetailsFeature)
	}

	enum CancelID {
		case searchQuery
		case page
		case search
		case favorites
	}

	var body: some ReducerOf<Self> {
		BindingReducer()

		Reduce { state, action in
			switch action {
			case let .view(action): viewBody(action, state: &state)
			case let .internal(action): internalBody(action, state: &state)
			case let .binding(action): bindingBody(action, state: &state)
			case .path, .alert: .none
			}
		}
		.ifLet(\.$alert, action: \.alert)
		.forEach(\.path, action: \.path)
	}
}

extension BreedSearchFeature.Path.State: Equatable {}
extension BreedSearchFeature.Path.Action: Equatable {}

// MARK: Bodies
private extension BreedSearchFeature {
	func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case .task:
			return observeFavorites()

		case .onAppear:
			guard state.breeds.isEmpty, state.loading == nil, state.searchQuery.isEmpty else { return .none }
			return fetchNextPage(state: &state)

		case .reload:
			return search(state: &state)

		case let .breedAppeared(id):
			guard state.shouldLoadNextPage(afterBreedAppeared: id) else { return .none }

			state.alert = nil

			return fetchNextPage(state: &state)

		case let .favoriteTapped(id, isFavorite):
			guard let breed = state.breeds.first(where: { $0.id == id }) else { return .none }
			return setFavorite(breed, isFavorite: isFavorite)

		case let .breedTapped(id):
			guard let breed = state.breeds.first(where: { $0.id == id }) else { return .none }
			state.path.append(.details(BreedDetailsFeature.State(breed: breed)))
			return .none
		}
	}

	func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case .searchQueryDebounced:
			return search(state: &state)

		case let .pageLoaded(breeds):
			state.loading = nil
			state.pagination.hasMorePages = breeds.count >= state.pagination.limit

			guard !breeds.isEmpty else { return .none }

			state.pagination.page += 1
			let newBreeds = breeds.filter { newBreed in
				!state.breeds.contains { $0.id == newBreed.id }
			}

			state.breeds += newBreeds.markingFavorites(state.favoriteIds)

			return storeBreeds(breeds)

		case let .pageFailed(failure):
			state.alert = .failure(message: failure.message)
			state.pagination.source = .local

			return fetchPage(state.pagination)

		case let .searchLoaded(breeds):
			state.loading = nil
			state.breeds = breeds.markingFavorites(state.favoriteIds)

			return storeBreeds(breeds)

		case let .searchFailed(query, failure):
			state.alert = .failure(message: failure.message)

			return searchStoredBreeds(query: query)

		case let .favoritesChanged(ids):
			state.favoriteIds = ids
			state.breeds = state.breeds.markingFavorites(ids)

			return .none

		case let .favoriteFailed(failure):
			state.alert = .failure(message: failure.message)

			return .none
		}
	}

	func bindingBody(_ action: BindingAction<State>, state: inout State) -> EffectOf<Self> {
		switch action {
		case \.searchQuery: debounceSearch()
		default: .none
		}
	}
}

// MARK: Effects
private extension BreedSearchFeature {
	func search(state: inout State) -> EffectOf<Self> {
		state.breeds = []
		state.alert = nil
		state.pagination = Pagination()

		guard !state.searchQuery.isEmpty else {
			state.loading = .page

			return .merge(
				.cancel(id: CancelID.search),
				fetchPage(state.pagination)
			)
		}

		state.loading = .search

		return .merge(
			.cancel(id: CancelID.page),
			searchBreeds(query: state.searchQuery)
		)
	}

	func debounceSearch() -> EffectOf<Self> {
		.run { send in
			try await clock.sleep(for: .milliseconds(150))
			await send(.internal(.searchQueryDebounced))
		}
		.cancellable(id: CancelID.searchQuery, cancelInFlight: true)
	}

	func fetchNextPage(state: inout State) -> EffectOf<Self> {
		guard state.canLoadNextPage else { return .none }

		state.loading = .page

		return fetchPage(state.pagination)
	}

	func fetchPage(_ pagination: Pagination) -> EffectOf<Self> {
		switch pagination.source {
		case .remote:
			return .run { send in
				let breeds = try await breedAPIService.fetchBreeds(page: pagination.page, limit: pagination.limit)

				await send(.internal(.pageLoaded(breeds)))
			} catch: { error, send in
				await send(.internal(.pageFailed(FailureType(error: error))))
			}.cancellable(id: CancelID.page, cancelInFlight: true)

		case .local:
			return .run { send in
				let breeds = await breedStorageService.fetchBreeds(page: pagination.page, limit: pagination.limit)
				await send(.internal(.pageLoaded(breeds)))
			}
			.cancellable(id: CancelID.page, cancelInFlight: true)
		}
	}

	func searchBreeds(query: String) -> EffectOf<Self> {
		.run { send in
			let breeds = try await breedAPIService.searchBreeds(query: query)
			await send(.internal(.searchLoaded(breeds)))
		} catch: { error, send in
			await send(.internal(.searchFailed(query: query, FailureType(error: error))))
		}.cancellable(id: CancelID.search, cancelInFlight: true)
	}

	func searchStoredBreeds(query: String) -> EffectOf<Self> {
		.run { send in
			let breeds = await breedStorageService.searchBreeds(query: query)
			await send(.internal(.searchLoaded(breeds)))
		}
		.cancellable(id: CancelID.search, cancelInFlight: true)
	}

	func storeBreeds(_ breeds: [CatBreed]) -> EffectOf<Self> {
		.run { _ in try? await breedStorageService.saveBreeds(breeds) }
	}

	func observeFavorites() -> EffectOf<Self> {
		.run { send in
			for await favorites in await favoritesClient.favorites() {
				await send(.internal(.favoritesChanged(Set(favorites.map(\.id)))))
			}
		}
		.cancellable(id: CancelID.favorites, cancelInFlight: true)
	}

	func setFavorite(_ breed: CatBreed, isFavorite: Bool) -> EffectOf<Self> {
		.run { _ in
			try await favoritesClient.setFavorite(breed: breed, isFavorite: isFavorite)
		} catch: { error, send in
			await send(.internal(.favoriteFailed(FailureType(error: error))))
		}
	}
}

// MARK: Helpers
private extension Array where Element == CatBreed {
	func markingFavorites(_ favoriteIds: Set<String>) -> Self {
		map { breed in
			var breed = breed
			breed.isFavorite = favoriteIds.contains(breed.id)
			return breed
		}
	}
}
