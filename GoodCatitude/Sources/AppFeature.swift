//
//  AppFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct AppFeature {
  enum Tab: String {
    case breeds = "Breeds"
    case favourites = "Favourites"
  }

  @ObservableState
  struct State: Equatable {
    var selectedTab: Tab = .breeds
    var search = BreedSearchFeature.State()
    var favourites = FavouriteBreedsFeature.State()
    var path = StackState<Path.State>()
  }

  enum Action: BindableAction {
    case binding(BindingAction<State>)
    case path(StackActionOf<Path>)

    case search(BreedSearchFeature.Action)
    case favourites(FavouriteBreedsFeature.Action)
  }

  @Reducer
  enum Path {
    case details(BreedDetailsFeature)
  }

  var body: some ReducerOf<Self> {
    BindingReducer()

    Scope(state: \.search, action: \.search) {
      BreedSearchFeature()
    }

    Scope(state: \.favourites, action: \.favourites) {
      FavouriteBreedsFeature()
    }

    Reduce { state, action in
      switch action {
      case let .search(.delegate(action)): searchBody(action, state: &state)
      case let .favourites(.delegate(action)): favouritesBody(action, state: &state)
      case let .path(action): pathBody(action, state: &state)
      case .binding, .search, .favourites: .none
      }
    }
    .forEach(\.path, action: \.path)
  }
}

extension AppFeature.Path.State: Equatable {}

// MARK: Bodies
private extension AppFeature {
  func searchBody(_ action: BreedSearchFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .didToggleFavourite(id, isFavourite):
      .send(.favourites(.view(.favouriteTapped(id: id, isFavourite: isFavourite))))
    }
  }

  func favouritesBody(_ action: FavouriteBreedsFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .didUpdateFavourites(favourites):
      for index in state.search.breeds.indices {
        state.search.breeds[index].isFavourite = favourites.contains { $0.id == state.search.breeds[index].id }
      }

      return .none
    }
  }

  func pathBody(_ action: StackActionOf<Path>, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .element(id, .details(.delegate(.didUpdateFavourite))):
      guard case let .details(details) = state.path[id: id] else {
        return .none
      }

      if let index = state.search.breeds.firstIndex(where: { $0.id == details.breed.id }) {
        state.search.breeds[index].isFavourite = details.breed.isFavourite
      }

      return .send(.favourites(.view(.reload)))

    default:
      return .none
    }
  }
}
