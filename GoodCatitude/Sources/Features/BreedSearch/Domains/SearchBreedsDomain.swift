//
//  SearchBreedsDomain.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct SearchBreedsDomain {
  @Dependency(\.breedSearchEnvironment) var environment

  struct State: Equatable {
    var isLoading = false
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case searchBreed(String)
    }

    enum InternalAction: Equatable {
      case searchResponse(_ query: String, Result<[CatBreed], BreedSearchFeature.BreedSearchError>)
      case localSearchResponse([CatBreed])
    }

    enum DelegateAction: Equatable {
      case didUpdateBreeds([CatBreed])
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
private extension SearchBreedsDomain {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .searchBreed(query):
      state.isLoading = true

      return search(query: query)
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .searchResponse(_, .success(breeds)), let .localSearchResponse(breeds):
      state.isLoading = false

      return .send(.delegate(.didUpdateBreeds(breeds)))

    case let .searchResponse(query, .failure(error)):
      print("[SearchBreedsDomain] Failed to search breeds: \(error)")

      return .merge(
        .send(.delegate(.didFail(BreedSearchFailureMessageHelper.makeFailure(for: error)))),
        searchLocally(query: query)
      )
    }
  }
}

// MARK: Effects
private extension SearchBreedsDomain {
  func search(query: String) -> EffectOf<Self> {
    .run { send in
      let result = await environment.searchBreeds(query)

      await send(.internal(.searchResponse(query, result)))
    }
  }

  func searchLocally(query: String) -> EffectOf<Self> {
    .run { send in
      let breeds = await environment.searchBreedsLocally(query)

      await send(.internal(.localSearchResponse(breeds)))
    }
  }
}
