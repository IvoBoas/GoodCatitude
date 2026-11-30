//
//  FavouriteBreedsFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct FavouriteBreedsFeature {
  @Dependency(\.favouriteBreedsEnvironment) var environment

  @ObservableState
  struct State: Equatable {
    var breeds: [CatBreed] = []
    var isLoading = false

    var fetchImageState = FetchImageFeature.State()
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case onAppear
      case reload
      case favouriteTapped(id: String, isFavourite: Bool)
    }

    enum InternalAction: Equatable {
      case favouritesLoaded([CatBreed])
    }

    enum DelegateAction: Equatable {
      case didUpdateFavourites([CatBreed])
    }

    case view(ViewAction)
    case `internal`(InternalAction)
    case delegate(DelegateAction)

    case fetchImage(FetchImageFeature.Action)
  }

  var body: some ReducerOf<Self> {
    Scope(state: \.fetchImageState, action: \.fetchImage) {
      FetchImageFeature()
    }

    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case let .internal(action): internalBody(action, state: &state)
      case let .fetchImage(.delegate(action)): fetchImageBody(action, state: &state)
      case .delegate, .fetchImage: .none
      }
    }
  }
}

// MARK: Bodies
private extension FavouriteBreedsFeature {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .onAppear:
      guard !state.isLoading, state.breeds.isEmpty else {
        return .none
      }

      return reloadFavourites(state: &state)

    case .reload:
      return reloadFavourites(state: &state)

    case let .favouriteTapped(id, isFavourite):
      return updateFavourite(id: id, isFavourite: isFavourite, state: &state)
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .favouritesLoaded(favourites):
      state.isLoading = false
      state.breeds = favourites.sorted { $0.name < $1.name }

      return .merge(
        .send(.delegate(.didUpdateFavourites(state.breeds))),
        fetchImages(for: state.breeds)
      )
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
}

// MARK: Effects
private extension FavouriteBreedsFeature {
  func reloadFavourites(state: inout State) -> EffectOf<Self> {
    state.isLoading = true

    return .run { send in
      let favourites = await environment.fetchFavouriteBreeds()

      await send(.internal(.favouritesLoaded(favourites)))
    }
    .cancellable(id: "feature.favourites.reload", cancelInFlight: true)
  }

  func updateFavourite(id: String, isFavourite: Bool, state: inout State) -> EffectOf<Self> {
    if isFavourite {
      state.isLoading = true
    }

    return .run { [breeds = state.breeds] send in
      _ = await environment.updateBreedIsFavorite(id, isFavourite)

      if isFavourite {
        await send(.internal(.favouritesLoaded(await environment.fetchFavouriteBreeds())))
      } else {
        await send(.internal(.favouritesLoaded(breeds.filter { $0.id != id })))
      }
    }
    .cancellable(id: "breedDetails.updateEntity", cancelInFlight: true)
  }

  func fetchImages(for breeds: [CatBreed]) -> EffectOf<Self> {
    .merge(
      breeds.map { EffectOf<Self>.send(.fetchImage(.view(.fetchImage($0.id, $0.referenceImageId)))) }
    )
  }
}
