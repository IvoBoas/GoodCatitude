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
  @Dependency(\.breedStorageService) var breedStorageService
  @Dependency(\.imageService) var imageService

  @ObservableState
  struct State: Equatable {
    var breeds: [CatBreed] = []
    var isLoading = false
    var path = StackState<Path.State>()
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case onAppear
      case reload
      case favouriteTapped(id: String, isFavourite: Bool)
    }

    enum InternalAction: Equatable {
      case favouritesLoaded([CatBreed])
      case imageLoaded(breedId: String, ImageSource)
    }

    enum DelegateAction: Equatable {
      case didUpdateFavourites([CatBreed])
    }

    case view(ViewAction)
    case `internal`(InternalAction)
    case delegate(DelegateAction)
    case path(StackActionOf<Path>)
  }

  @Reducer
  enum Path {
    case details(BreedDetailsFeature)
  }

	enum CancelID {
		case reload
		case updateFavourite
	}

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case let .view(action): viewBody(action, state: &state)
      case let .internal(action): internalBody(action, state: &state)
      case let .path(action): pathBody(action, state: &state)
      case .delegate: .none
      }
    }
    .forEach(\.path, action: \.path)
  }
}

extension FavouriteBreedsFeature.Path.State: Equatable {}
extension FavouriteBreedsFeature.Path.Action: Equatable {}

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

    case let .imageLoaded(breedId, source):
      if let index = state.breeds.firstIndex(where: { $0.id == breedId }) {
        state.breeds[index].image = source
      }

      return .none
    }
  }

  func pathBody(_ action: StackActionOf<Path>, state: inout State) -> EffectOf<Self> {
    switch action {
    case .element(_, .details(.delegate(.didUpdateFavourite))): reloadFavourites(state: &state)
    default: .none
    }
  }
}

// MARK: Effects
private extension FavouriteBreedsFeature {
  func reloadFavourites(state: inout State) -> EffectOf<Self> {
    state.isLoading = true

    return .run { send in
      await send(.internal(.favouritesLoaded(await breedStorageService.fetchFavourites())))
    }
    .cancellable(id: CancelID.reload, cancelInFlight: true)
  }

  func updateFavourite(id: String, isFavourite: Bool, state: inout State) -> EffectOf<Self> {
    if isFavourite {
      state.isLoading = true
    }

    return .run { [breeds = state.breeds] send in
      try? await breedStorageService.setFavourite(id: id, isFavourite: isFavourite)

      if isFavourite {
        await send(.internal(.favouritesLoaded(await breedStorageService.fetchFavourites())))
      } else {
        await send(.internal(.favouritesLoaded(breeds.filter { $0.id != id })))
      }
    }
    .cancellable(id: CancelID.updateFavourite, cancelInFlight: true)
  }

  func fetchImages(for breeds: [CatBreed]) -> EffectOf<Self> {
    .merge(
      breeds.map { breed -> EffectOf<Self> in
        .run(priority: .background) { send in
          guard let source = await imageService.imageSource(for: breed) else {
            return
          }

          await send(.internal(.imageLoaded(breedId: breed.id, source)))
        }
      }
    )
  }
}
