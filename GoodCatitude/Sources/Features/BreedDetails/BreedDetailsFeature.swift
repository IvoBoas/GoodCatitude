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
      case favouriteTapped
    }

    enum DelegateAction: Equatable {
      case didUpdateFavourite
      case didFail(FailureType)
    }

    case view(ViewAction)
    case delegate(DelegateAction)
  }

	enum CancelID {
		case updateFavourite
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
    case .favouriteTapped:
      state.breed.isFavourite.toggle()

      return updateFavourite(id: state.breed.id, isFavourite: state.breed.isFavourite)
    }
  }
}

// MARK: Effects
private extension BreedDetailsFeature {
  func updateFavourite(id: String, isFavourite: Bool) -> EffectOf<Self> {
    .run { send in
      try await breedStorageService.setFavourite(id: id, isFavourite: isFavourite)

      await send(.delegate(.didUpdateFavourite))
    } catch: { error, send in
      await send(.delegate(.didFail(FailureType(error: error))))
    }
    .cancellable(id: CancelID.updateFavourite, cancelInFlight: true)
  }
}
