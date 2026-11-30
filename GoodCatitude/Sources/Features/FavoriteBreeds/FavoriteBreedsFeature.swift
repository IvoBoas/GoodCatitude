//
//  FavoriteBreedsFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct FavoriteBreedsFeature {
  @Dependency(\.favoritesClient) var favoritesClient

  @ObservableState
  struct State: Equatable {
    var breeds: [CatBreed] = []
    var isLoading = true
    var path = StackState<Path.State>()
    @Presents var alert: AlertState<Action.AlertAction>?
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case task
      case favoriteTapped(id: String, isFavorite: Bool)
      case breedTapped(id: String)
    }

    enum InternalAction: Equatable {
      case favoritesChanged([CatBreed])
      case favoriteFailed(FailureType)
    }

    enum AlertAction: Equatable {}

    case view(ViewAction)
    case `internal`(InternalAction)
    case alert(PresentationAction<AlertAction>)
    case path(StackActionOf<Path>)
  }

  @Reducer
  enum Path {
    case details(BreedDetailsFeature)
  }

  enum CancelID {
    case favorites
  }

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case let .internal(action): internalBody(action, state: &state)
      case .alert, .path: .none
      }
    }
    .ifLet(\.$alert, action: \.alert)
    .forEach(\.path, action: \.path)
  }
}

extension FavoriteBreedsFeature.Path.State: Equatable {}
extension FavoriteBreedsFeature.Path.Action: Equatable {}

// MARK: Bodies
private extension FavoriteBreedsFeature {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .task:
      return observeFavorites()

    case let .favoriteTapped(id, isFavorite):
      guard let breed = state.breeds.first(where: { $0.id == id }) else {
        return .none
      }

      return setFavorite(breed, isFavorite: isFavorite)

    case let .breedTapped(id):
      guard let breed = state.breeds.first(where: { $0.id == id }) else {
        return .none
      }

      state.path.append(.details(BreedDetailsFeature.State(breed: breed)))

      return .none
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .favoritesChanged(favorites):
      state.isLoading = false
      state.breeds = favorites

      return .none

    case let .favoriteFailed(failure):
      state.alert = .failure(message: failure.message)

      return .none
    }
  }
}

// MARK: Effects
private extension FavoriteBreedsFeature {
  func observeFavorites() -> EffectOf<Self> {
    .run { send in
      for await favorites in await favoritesClient.favorites() {
        await send(.internal(.favoritesChanged(favorites)))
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
