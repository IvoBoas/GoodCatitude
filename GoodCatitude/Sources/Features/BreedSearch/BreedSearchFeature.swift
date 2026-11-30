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
  @Dependency(\.imageService) var imageService
  @Dependency(\.continuousClock) var clock

  @ObservableState
  struct State: Equatable {
    var breeds: [CatBreed] = []
    var searchQuery = ""
    var pagination = Pagination()
    var isSearching = false
    var path = StackState<Path.State>()
    @Presents var alert: AlertState<Action.AlertAction>?

    var isLoading: Bool {
      pagination.isLoading || isSearching
    }

    func isLastBreed(id: String) -> Bool {
      breeds.last?.id == id || breeds.isEmpty
    }
  }

  struct Pagination: Equatable {
    enum Source: Equatable {
      case remote
      case local
    }

    var page = 0
    var limit = 12
    var hasMorePages = true
    var isLoading = false
    var source = Source.remote

    var canLoadNextPage: Bool {
      hasMorePages && !isLoading
    }
  }

  enum Action: ViewAction, BindableAction, Equatable {
    enum ViewAction: Equatable {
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
      case imageLoaded(breedId: String, ImageSource)
    }

    enum DelegateAction: Equatable {
      case didToggleFavorite(id: String, isFavorite: Bool)
      case didUpdateFavorite
    }

    enum AlertAction: Equatable {}

    case view(ViewAction)
    case `internal`(InternalAction)
    case delegate(DelegateAction)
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
	}

  var body: some ReducerOf<Self> {
    BindingReducer()

    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case let .internal(action): internalBody(action, state: &state)
      case let .path(action): pathBody(action, state: &state)
      case let .binding(action): bindingBody(action, state: &state)
      case .delegate, .alert: .none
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
    case .onAppear:
      guard state.breeds.isEmpty, !state.isLoading, state.searchQuery.isEmpty else { return .none }
      return fetchNextPage(state: &state)

    case .reload:
      return search(state: &state)

    case let .breedAppeared(id):
      guard state.isLastBreed(id: id), state.searchQuery.isEmpty else {
        return .none
      }

      if state.pagination.canLoadNextPage {
        state.alert = nil
      }

      return fetchNextPage(state: &state)

    case let .favoriteTapped(id, isFavorite):
      if let index = state.breeds.firstIndex(where: { $0.id == id }) {
        state.breeds[index].isFavorite = isFavorite
      }

      return .send(.delegate(.didToggleFavorite(id: id, isFavorite: isFavorite)))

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
      state.pagination.isLoading = false

      guard !breeds.isEmpty else {
        state.pagination.hasMorePages = false

        return .none
      }

      state.pagination.page += 1
      state.breeds += breeds.filter { newBreed in
        !state.breeds.contains { $0.id == newBreed.id }
      }

      return .merge(
        fetchImages(for: breeds),
        storeBreeds(breeds)
      )

    case let .pageFailed(failure):
      state.alert = .failure(message: failure.message)
      state.pagination.isLoading = false
      state.pagination.source = .local

      return fetchNextPage(state: &state)

    case let .searchLoaded(breeds):
      state.isSearching = false
      state.breeds = breeds

      return .merge(
        fetchImages(for: breeds),
        storeBreeds(breeds)
      )

    case let .searchFailed(query, failure):
      state.alert = .failure(message: failure.message)

      return searchStoredBreeds(query: query)

    case let .imageLoaded(breedId, source):
      if let index = state.breeds.firstIndex(where: { $0.id == breedId }) {
        state.breeds[index].image = source
      }

      return .none
    }
  }

  func pathBody(_ action: StackActionOf<Path>, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .element(id, .details(.delegate(.didUpdateFavorite))):
      guard case let .details(details) = state.path[id: id] else {
        return .none
      }

      if let index = state.breeds.firstIndex(where: { $0.id == details.breed.id }) {
        state.breeds[index].isFavorite = details.breed.isFavorite
      }

      return .send(.delegate(.didUpdateFavorite))

    default:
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
    state.isSearching = !state.searchQuery.isEmpty

    guard state.isSearching else {
      return .merge(
        .cancel(id: CancelID.search),
        fetchNextPage(state: &state)
      )
    }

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
    guard state.pagination.canLoadNextPage else {
      return .none
    }

    state.pagination.isLoading = true

    let pagination = state.pagination

    switch pagination.source {
    case .remote:
      return .run { send in
        let breeds = try await breedAPIService.fetchBreeds(page: pagination.page, limit: pagination.limit)

        await send(.internal(.pageLoaded(breeds)))
      } catch: { error, send in
        await send(.internal(.pageFailed(FailureType(error: error))))
      }
      .cancellable(id: CancelID.page, cancelInFlight: true)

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
      await send(.internal(.searchLoaded(try await breedAPIService.searchBreeds(query: query))))
    } catch: { error, send in
      await send(.internal(.searchFailed(query: query, FailureType(error: error))))
    }
    .cancellable(id: CancelID.search, cancelInFlight: true)
  }

  func searchStoredBreeds(query: String) -> EffectOf<Self> {
    .run { send in
      await send(.internal(.searchLoaded(await breedStorageService.searchBreeds(query: query))))
    }
    .cancellable(id: CancelID.search, cancelInFlight: true)
  }

  func storeBreeds(_ breeds: [CatBreed]) -> EffectOf<Self> {
    .run { _ in
      try? await breedStorageService.saveBreeds(breeds)
    }
  }

  func fetchImages(for breeds: [CatBreed]) -> EffectOf<Self> {
    .merge(
      breeds.map { breed -> EffectOf<Self> in
        .run(priority: .background) { send in
          guard let source = await imageService.imageSource(for: breed) else {
            return
          }

          await send(.internal(.imageLoaded(breedId: breed.id, source)))
        }
      }
    )
  }
}

// MARK: Factory
private extension AlertState where Action == BreedSearchFeature.Action.AlertAction {
  static func failure(message: String) -> Self {
    AlertState {
      TextState(message)
    }
  }
}
