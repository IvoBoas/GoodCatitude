//
//  FetchImageFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct FetchImageFeature {
  @Dependency(\.fetchImageEnvironment) var environment

  struct State: Equatable {}

  enum Action: ViewAction, Equatable {
    enum ViewAction: Equatable {
      case fetchImage(_ breedId: String, _ imageId: String?)
    }

    enum InternalAction: Equatable {
      case imageInfoLoaded(_ breedId: String, Result<ImageSource, BreedSearchFeature.BreedSearchError>)
      case imageDataLoaded(_ breedId: String, _ imageId: String, Result<Data, BreedSearchFeature.BreedSearchError>)
    }

    enum DelegateAction: Equatable {
      case didUpdateImage(_ breedId: String, ImageSource)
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
private extension FetchImageFeature {
  func viewBody(_ action: Action.ViewAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .fetchImage(breedId, imageId):
      guard let imageId else {
        return .send(.delegate(.didUpdateImage(breedId, .assets(.defaultBreedAvatar))))
      }

      return fetchImage(breedId: breedId, imageId: imageId)
    }
  }

  func internalBody(_ action: Action.InternalAction, state: inout State) -> EffectOf<Self> {
    switch action {
    case let .imageInfoLoaded(breedId, .success(.remote(imageId, url))):
      return fetchRemoteImageData(breedId: breedId, imageId: imageId, url: url)

    case let .imageInfoLoaded(breedId, .success(source)):
      return .send(.delegate(.didUpdateImage(breedId, source)))

    case let .imageInfoLoaded(_, .failure(error)):
      print("[FetchImageFeature] Failed to fetch image info: \(error)")

      return .send(.delegate(.didFail(BreedSearchFailureMessageHelper.makeFailure(for: error))))

    case let .imageDataLoaded(breedId, imageId, .success(data)):
      return .merge(
        .send(.delegate(.didUpdateImage(breedId, .local(imageId, data)))),
        storeImageLocally(imageId: imageId, data: data)
      )

    case let .imageDataLoaded(_, _, .failure(error)):
      print("[FetchImageFeature] Failed to fetch image data: \(error)")

      return .send(.delegate(.didFail(BreedSearchFailureMessageHelper.makeFailure(for: error))))
    }
  }
}

// MARK: Effects
private extension FetchImageFeature {
  func fetchImage(breedId: String, imageId: String) -> EffectOf<Self> {
    .run(priority: .background) { send in
      if let localImage = environment.loadLocalImage(imageId) {
        await send(.internal(.imageInfoLoaded(breedId, .success(.local(imageId, localImage)))))
      } else {
        await send(.internal(.imageInfoLoaded(breedId, await environment.fetchImageInfo(imageId))))
      }
    }
  }

  func fetchRemoteImageData(breedId: String, imageId: String, url: String) -> EffectOf<Self> {
    .run { send in
      let result = await environment.fetchRemoteImageData(url)

      await send(.internal(.imageDataLoaded(breedId, imageId, result)))
    }
  }

  func storeImageLocally(imageId: String, data: Data) -> EffectOf<Self> {
    .run(priority: .background) { _ in
      environment.storeImageLocally(data, imageId)
    }
  }
}
