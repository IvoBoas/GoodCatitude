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
  @Dependency(\.favouriteBreedsEnvironment) var environment

  @ObservableState
  struct State: Equatable {
    var breed: CatBreed
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case favouriteTapped
    }

    enum InternalAction: Equatable {
      case storageResult(EmptyResult<CrudError>)
    }

    enum DelegateAction: Equatable {
      case didUpdateFavourite
      case didFail(FailureType)
    }

    case view(ViewAction)
    case `internal`(InternalAction)
    case delegate(DelegateAction)
  }

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case let .internal(action): internalBody(action, state: &state)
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

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .storageResult(.success):
      return .send(.delegate(.didUpdateFavourite))

    case let .storageResult(.error(error)):
      print("[BreedDetailsFeature] Failed to update favourite: \(error)")

      return .send(.delegate(.didFail(BreedSearchFailureMessageHelper.makeFailure(for: .storeBreedsFailed(error)))))
    }
  }
}

// MARK: Effects
private extension BreedDetailsFeature {
  func updateFavourite(id: String, isFavourite: Bool) -> EffectOf<Self> {
    .run { send in
      let result = await environment.updateBreedIsFavorite(id, isFavourite)

      await send(.internal(.storageResult(result)))
    }
    .cancellable(id: "breedDetails.updateEntity", cancelInFlight: true)
  }
}
