//
//  LocalStorageDomain.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct LocalStorageDomain {
  @Dependency(\.breedSearchEnvironment) var environment

  struct State: Equatable {}

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case storeBreeds([CatBreed])
    }

    enum InternalAction: Equatable {
      case storeResult(EmptyResult<CrudError>)
    }

    enum DelegateAction: Equatable {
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
private extension LocalStorageDomain {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .storeBreeds(breeds): storeBreeds(breeds)
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .storeResult(.success):
      return .none

    case let .storeResult(.error(error)):
      print("[LocalStorageDomain] Failed to store breeds: \(error)")

      return .send(.delegate(.didFail(BreedSearchFailureMessageHelper.makeFailure(for: .storeBreedsFailed(error)))))
    }
  }
}

// MARK: Effects
private extension LocalStorageDomain {
  func storeBreeds(_ breeds: [CatBreed]) -> EffectOf<Self> {
    .run { send in
      let result = await environment.storeBreedsLocally(breeds)

      await send(.internal(.storeResult(result)))
    }
  }
}
