//
//  BreedDetailsFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct BreedDetailsFeature {
	@Dependency(\.breedAPIService) var breedAPIService
	@Dependency(\.favoritesClient) var favoritesClient

	@ObservableState
	struct State: Equatable {
		var breed: CatBreed
		var galleryImages: [CatImage] = []
		@Presents var route: Route.State?
		@Presents var alert: AlertState<Action.AlertAction>?

		var photoImageIds: [String] {
			let imageIds = [breed.referenceImageId].compactMap { $0 } + galleryImages.map(\.id)
			let visibleCount = imageIds.count / .photoRowSize * .photoRowSize

			return Array(imageIds.prefix(visibleCount))
		}
	}

	enum Action: ViewAction, Equatable {
		enum ViewAction: Equatable {
			case task
			case onAppear
			case favoriteTapped
			case photoTapped(id: String)
		}

		enum InternalAction: Equatable {
			case galleryLoaded([CatImage])
			case favoriteChanged(Bool)
			case favoriteFailed(FailureType)
		}

		enum AlertAction: Equatable {}

		case view(ViewAction)
		case `internal`(InternalAction)
		case route(PresentationAction<Route.Action>)
		case alert(PresentationAction<AlertAction>)
	}

	@Reducer
	enum Route {
		@ReducerCaseIgnored
		case photo(id: String)
	}

	enum CancelID {
		case favorites
		case gallery
	}

	var body: some ReducerOf<Self> {
		Reduce { state, action in
			switch action {
			case let .view(action): viewBody(action, state: &state)
			case let .internal(action): internalBody(action, state: &state)
			case .route, .alert: .none
			}
		}
		.ifLet(\.$route, action: \.route)
		.ifLet(\.$alert, action: \.alert)
	}
}

// MARK: Bodies
private extension BreedDetailsFeature {
	func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case .task:
			return observeFavorite(breedId: state.breed.id)

		case .onAppear:
			guard state.galleryImages.isEmpty else { return .none }

			return fetchGallery(breedId: state.breed.id)

		case .favoriteTapped:
			return setFavorite(state.breed, isFavorite: !state.breed.isFavorite)

		case let .photoTapped(id):
			state.route = .photo(id: id)
			return .none
		}
	}

	func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case let .galleryLoaded(images):
			state.galleryImages = Array(
				images
					.filter { $0.id != state.breed.referenceImageId }
					.prefix(.galleryImageCount)
			)

			return .none

		case let .favoriteChanged(isFavorite):
			state.breed.isFavorite = isFavorite

			return .none

		case let .favoriteFailed(failure):
			state.alert = .failure(message: failure.message)

			return .none
		}
	}
}

// MARK: Effects
private extension BreedDetailsFeature {
	func fetchGallery(breedId: String) -> EffectOf<Self> {
		.run { send in
			let images = try await breedAPIService.fetchBreedImages(breedId: breedId, limit: .galleryFetchLimit)
			await send(.internal(.galleryLoaded(images)))
		}.cancellable(id: CancelID.gallery, cancelInFlight: true)
	}

	func observeFavorite(breedId: String) -> EffectOf<Self> {
		.run { send in
			for await favorites in await favoritesClient.favorites() {
				await send(.internal(.favoriteChanged(favorites.contains { $0.id == breedId })))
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

extension BreedDetailsFeature.Route.State: Equatable {}
extension BreedDetailsFeature.Route.Action: Equatable {}

// MARK: Constants
private extension Int {
	static let galleryFetchLimit: Self = 8
	static let galleryImageCount: Self = 5
	static let photoRowSize: Self = 3
}
