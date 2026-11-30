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
  @Dependency(\.continuousClock) var clock

  @ObservableState
  struct State: Equatable {
    var breeds: [CatBreed] = []
    var searchQuery: String = ""
    @Presents var alert: AlertState<Action.AlertAction>?

    var fetchBreedsState = FetchBreedsDomain.State()
    var fetchImageState = FetchImageFeature.State()
    var searchBreedsState = SearchBreedsDomain.State()
    var localStorageState = LocalStorageDomain.State()

    var isLoading: Bool {
      fetchBreedsState.isLoading || searchBreedsState.isLoading
    }

    func isLastBreed(id: String) -> Bool {
      breeds.last?.id == id || breeds.isEmpty
    }
  }

  enum Action: ViewAction, BindableAction, Equatable {
    enum ViewAction: Equatable {
      case onAppear
      case reload
      case breedAppeared(id: String)
      case favouriteTapped(id: String, isFavourite: Bool)
    }

    enum InternalAction: Equatable {
      case searchQueryDebounced
    }

    enum DelegateAction: Equatable {
      case didToggleFavourite(id: String, isFavourite: Bool)
    }

    enum AlertAction: Equatable {}

    case view(ViewAction)
    case `internal`(InternalAction)
    case delegate(DelegateAction)
    case alert(PresentationAction<AlertAction>)
    case binding(BindingAction<State>)

    case fetchBreeds(FetchBreedsDomain.Action)
    case fetchImage(FetchImageFeature.Action)
    case searchBreeds(SearchBreedsDomain.Action)
    case localStorage(LocalStorageDomain.Action)
  }

  enum BreedSearchError: Error, Equatable {
    case fetchBreedsFailed(HttpError)
    case fetchImageFailed(HttpError)
    case storeBreedsFailed(CrudError)
  }

  var body: some ReducerOf<Self> {
    BindingReducer()

    Scope(state: \.fetchBreedsState, action: \.fetchBreeds) {
      FetchBreedsDomain()
    }

    Scope(state: \.fetchImageState, action: \.fetchImage) {
      FetchImageFeature()
    }

    Scope(state: \.searchBreedsState, action: \.searchBreeds) {
      SearchBreedsDomain()
    }

    Scope(state: \.localStorageState, action: \.localStorage) {
      LocalStorageDomain()
    }

    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case let .internal(action): internalBody(action, state: &state)
      case let .binding(action): bindingBody(action, state: &state)
      case let .fetchBreeds(.delegate(action)): fetchBreedsBody(action, state: &state)
      case let .fetchImage(.delegate(action)): fetchImageBody(action, state: &state)
      case let .searchBreeds(.delegate(action)): searchBreedsBody(action, state: &state)
      case .delegate, .alert, .fetchBreeds, .fetchImage, .searchBreeds, .localStorage: .none
      }
    }
    .ifLet(\.$alert, action: \.alert)
  }
}

// MARK: Bodies
private extension BreedSearchFeature {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .onAppear:
      guard state.breeds.isEmpty, !state.isLoading, state.searchQuery.isEmpty else {
        return .none
      }

      return .send(.fetchBreeds(.view(.fetchNextPage)))

    case .reload:
      return search(state: &state)

    case let .breedAppeared(id):
      guard state.isLastBreed(id: id), state.searchQuery.isEmpty else {
        return .none
      }

      if state.fetchBreedsState.canLoadNextPage {
        state.alert = nil
      }

      return .send(.fetchBreeds(.view(.fetchNextPage)))

    case let .favouriteTapped(id, isFavourite):
      if let index = state.breeds.firstIndex(where: { $0.id == id }) {
        state.breeds[index].isFavourite = isFavourite
      }

      return .send(.delegate(.didToggleFavourite(id: id, isFavourite: isFavourite)))
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .searchQueryDebounced: search(state: &state)
    }
  }

  func bindingBody(_ action: BindingAction<State>, state: inout State) -> EffectOf<Self> {
    switch action {
    case \.searchQuery: debounceSearch()
    default: .none
    }
  }

  func fetchBreedsBody(_ action: FetchBreedsDomain.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .didFetchBreeds(breeds):
      state.breeds += breeds.filter { newBreed in
        !state.breeds.contains { $0.id == newBreed.id }
      }

      return .merge(
        fetchImages(for: breeds),
        .send(.localStorage(.view(.storeBreeds(breeds))))
      )

    case let .didFail(failure):
      state.alert = .failure(message: failure.message)

      return .none
    }
  }

  func fetchImageBody(_ action: FetchImageFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .didUpdateImage(breedId, source):
      if let index = state.breeds.firstIndex(where: { $0.id == breedId }) {
        state.breeds[index].image = source
      }

      return .none

    case .didFail:
      return .none
    }
  }

  func searchBreedsBody(_ action: SearchBreedsDomain.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .didUpdateBreeds(breeds):
      state.breeds = breeds

      return .merge(
        fetchImages(for: breeds),
        .send(.localStorage(.view(.storeBreeds(breeds))))
      )

    case let .didFail(failure):
      state.alert = .failure(message: failure.message)

      return .none
    }
  }
}

// MARK: Effects
private extension BreedSearchFeature {
  func search(state: inout State) -> EffectOf<Self> {
    let query = state.searchQuery

    state.breeds = []
    state.alert = nil

    return .merge(
      .send(.fetchBreeds(.view(.resetPagination))),
      .send(query.isEmpty ? .fetchBreeds(.view(.fetchNextPage)) : .searchBreeds(.view(.searchBreed(query))))
    )
  }

  func debounceSearch() -> EffectOf<Self> {
    .run { send in
      try await clock.sleep(for: .milliseconds(150))

      await send(.internal(.searchQueryDebounced))
    }
    .cancellable(id: "searchQuery", cancelInFlight: true)
  }

  func fetchImages(for breeds: [CatBreed]) -> EffectOf<Self> {
    .merge(
      breeds.map { EffectOf<Self>.send(.fetchImage(.view(.fetchImage($0.id, $0.referenceImageId)))) }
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
