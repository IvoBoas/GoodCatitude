//
//  FetchBreedsDomain.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct FetchBreedsDomain {
  @Dependency(\.breedSearchEnvironment) var environment

  struct State: Equatable {
    let pageLimit: Int = 12
    var currentPage: Int = 0
    var hasMorePages = true
    var isLoading = false
    var fetchingLocal = false

    var canLoadNextPage: Bool {
      hasMorePages && !isLoading
    }
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case resetPagination
      case fetchNextPage
    }

    enum InternalAction: Equatable {
      case breedsLoaded(Result<[CatBreed], BreedSearchFeature.BreedSearchError>)
      case localBreedsLoaded([CatBreed])
    }

    enum DelegateAction: Equatable {
      case didFetchBreeds([CatBreed])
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
private extension FetchBreedsDomain {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .resetPagination:
      state.currentPage = 0
      state.hasMorePages = true
      state.isLoading = false
      state.fetchingLocal = false

      return .none

    case .fetchNextPage:
      return fetchNextPage(state: &state)
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .breedsLoaded(.success(breeds)), let .localBreedsLoaded(breeds):
      state.isLoading = false

      guard !breeds.isEmpty else {
        state.hasMorePages = false

        return .none
      }

      state.currentPage += 1

      return .send(.delegate(.didFetchBreeds(breeds)))

    case let .breedsLoaded(.failure(error)):
      print("[FetchBreedsDomain] Failed to fetch breeds: \(error)")

      state.isLoading = false
      state.fetchingLocal = true

      return .merge(
        .send(.delegate(.didFail(BreedSearchFailureMessageHelper.makeFailure(for: error)))),
        fetchNextPage(state: &state)
      )
    }
  }
}

// MARK: Effects
private extension FetchBreedsDomain {
  func fetchNextPage(state: inout State) -> EffectOf<Self> {
    guard state.canLoadNextPage else {
      return .none
    }

    state.isLoading = true

    return .run { [page = state.currentPage, limit = state.pageLimit, fetchingLocal = state.fetchingLocal] send in
      if fetchingLocal {
        await send(.internal(.localBreedsLoaded(await environment.fetchLocalBreeds(page, limit))))
      } else {
        await send(.internal(.breedsLoaded(await environment.fetchBreeds(page, limit))))
      }
    }
  }
}
