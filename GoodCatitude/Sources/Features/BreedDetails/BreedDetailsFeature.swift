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
  @Dependency(\.breedAPIService) var breedAPIService
  @Dependency(\.breedStorageService) var breedStorageService

  @ObservableState
  struct State: Equatable {
    var breed: CatBreed
    var galleryImages: [CatImage] = []
  }

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case onAppear
      case favoriteTapped
    }

    enum InternalAction: Equatable {
      case galleryLoaded([CatImage])
    }

    enum DelegateAction: Equatable {
      case didUpdateFavorite
      case didFail(FailureType)
    }

    case view(ViewAction)
    case `internal`(InternalAction)
    case delegate(DelegateAction)
  }

	enum CancelID {
		case updateFavorite
		case gallery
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
    case .onAppear:
      guard state.galleryImages.isEmpty else { return .none }

      return fetchGallery(breedId: state.breed.id)

    case .favoriteTapped:
      state.breed.isFavorite.toggle()

      return updateFavorite(id: state.breed.id, isFavorite: state.breed.isFavorite)
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .galleryLoaded(images):
      state.galleryImages = Array(
        images
          .filter { $0.id != state.breed.referenceImageId }
          .prefix(.galleryImageCount)
      )

      return .none
    }
  }
}

// MARK: Effects
private extension BreedDetailsFeature {
  func fetchGallery(breedId: String) -> EffectOf<Self> {
    .run { send in
      let images = try await breedAPIService.fetchBreedImages(breedId: breedId, limit: .galleryFetchLimit)

      await send(.internal(.galleryLoaded(images)))
    } catch: { _, _ in }
    .cancellable(id: CancelID.gallery, cancelInFlight: true)
  }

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

// MARK: Constants
private extension Int {
  static let galleryFetchLimit: Self = 8
  static let galleryImageCount: Self = 5
}
