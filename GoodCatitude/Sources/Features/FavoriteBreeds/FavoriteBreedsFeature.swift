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
      case favoriteTapped(id: String, isFavorite: Bool)
      case breedTapped(id: String)
    }

    enum InternalAction: Equatable {
      case favoritesLoaded([CatBreed])
      case imageLoaded(breedId: String, ImageSource)
    }

    enum DelegateAction: Equatable {
      case didUpdateFavorites([CatBreed])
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
		case updateFavorite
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

extension FavoriteBreedsFeature.Path.State: Equatable {}
extension FavoriteBreedsFeature.Path.Action: Equatable {}

// MARK: Bodies
private extension FavoriteBreedsFeature {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case .onAppear:
      guard !state.isLoading, state.breeds.isEmpty else {
        return .none
      }

      return reloadFavorites(state: &state)

    case .reload:
      return reloadFavorites(state: &state)

    case let .favoriteTapped(id, isFavorite):
      return updateFavorite(id: id, isFavorite: isFavorite, state: &state)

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
    case let .favoritesLoaded(favorites):
      state.isLoading = false
      state.breeds = favorites.sorted { $0.name < $1.name }

      return .merge(
        .send(.delegate(.didUpdateFavorites(state.breeds))),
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
    case .element(_, .details(.delegate(.didUpdateFavorite))): reloadFavorites(state: &state)
    default: .none
    }
  }
}

// MARK: Effects
private extension FavoriteBreedsFeature {
  func reloadFavorites(state: inout State) -> EffectOf<Self> {
    state.isLoading = true

    return .run { send in
      await send(.internal(.favoritesLoaded(await breedStorageService.fetchFavorites())))
    }
    .cancellable(id: CancelID.reload, cancelInFlight: true)
  }

  func updateFavorite(id: String, isFavorite: Bool, state: inout State) -> EffectOf<Self> {
    if isFavorite {
      state.isLoading = true
    }

    return .run { [breeds = state.breeds] send in
      try? await breedStorageService.setFavorite(id: id, isFavorite: isFavorite)

      if isFavorite {
        await send(.internal(.favoritesLoaded(await breedStorageService.fetchFavorites())))
      } else {
        await send(.internal(.favoritesLoaded(breeds.filter { $0.id != id })))
      }
    }
    .cancellable(id: CancelID.updateFavorite, cancelInFlight: true)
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
