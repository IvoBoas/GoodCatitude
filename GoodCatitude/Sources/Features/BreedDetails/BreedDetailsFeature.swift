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
  @Dependency(\.breedStorageService) var breedStorageService

  @ObservableState
  struct State: Equatable {
    var breed: CatBreed
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case favoriteTapped
    }

    enum DelegateAction: Equatable {
      case didUpdateFavorite
      case didFail(FailureType)
    }

    case view(ViewAction)
    case delegate(DelegateAction)
  }

	enum CancelID {
		case updateFavorite
	}

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case .delegate: .none
      }
    }
  }
}

// MARK: Bodies
private extension BreedDetailsFeature {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .favoriteTapped:
      state.breed.isFavorite.toggle()

      return updateFavorite(id: state.breed.id, isFavorite: state.breed.isFavorite)
    }
  }
}

// MARK: Effects
private extension BreedDetailsFeature {
  func updateFavorite(id: String, isFavorite: Bool) -> EffectOf<Self> {
    .run { send in
      try await breedStorageService.setFavorite(id: id, isFavorite: isFavorite)

      await send(.delegate(.didUpdateFavorite))
    } catch: { error, send in
      await send(.delegate(.didFail(FailureType(error: error))))
    }
    .cancellable(id: CancelID.updateFavorite, cancelInFlight: true)
  }
}
