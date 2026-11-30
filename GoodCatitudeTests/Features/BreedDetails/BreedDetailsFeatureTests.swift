//
//  BreedDetailsFeatureTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import XCTest
@testable import GoodCatitude

@MainActor
final class BreedDetailsFeatureTests: XCTestCase {
  func testTask_TracksFavoriteStatusFromClient() async {
    let breed = TestsSeeds.breedSeeds[0]
    let (stream, continuation) = AsyncStream.makeStream(of: [CatBreed].self)
    let store = makeSUT {
      $0.favoritesClient.favorites = { stream }
    }

    let task = await store.send(.view(.task))

    continuation.yield([CatBreed(id: breed.id, name: breed.name, isFavorite: true)])

    await store.receive(.internal(.favoriteChanged(true))) {
      $0.breed.isFavorite = true
    }

    continuation.yield([])

    await store.receive(.internal(.favoriteChanged(false))) {
      $0.breed.isFavorite = false
    }

    await task.cancel()
  }

  func testFavoriteTapped_SetsFavoriteThroughClient() async {
    let updatedFavorite = LockIsolated<(String, Bool)?>(nil)
    let store = makeSUT {
      $0.favoritesClient.setFavorite = { breed, isFavorite in updatedFavorite.setValue((breed.id, isFavorite)) }
    }

    await store.send(.view(.favoriteTapped))

    await store.finish()

    XCTAssertEqual(updatedFavorite.value?.0, "1")
    XCTAssertEqual(updatedFavorite.value?.1, true)
  }

  func testFavoriteTapped_Failure_ShowsAlert() async {
    let failure = FailureType(error: CrudError.saveChangesFailed)
    let store = makeSUT {
      $0.favoritesClient.setFavorite = { _, _ in throw CrudError.saveChangesFailed }
    }

    await store.send(.view(.favoriteTapped))

    await store.receive(.internal(.favoriteFailed(failure))) {
      $0.alert = AlertState { TextState(failure.message) }
    }
  }

  func testOnAppear_LoadsGalleryWithoutReferenceImage() async {
    let images = (1...8).map { CatImage(id: "\($0)", url: "https://cdn2.thecatapi.com/images/\($0).jpg") }
    let store = makeSUT {
      $0.breedAPIService.fetchBreedImages = { _, _ in images }
    }

    await store.send(.view(.onAppear))

    await store.receive(.internal(.galleryLoaded(images))) {
      $0.galleryImages = Array(images[1...5])
    }
  }

  func testOnAppear_GalleryFailure_KeepsGalleryEmpty() async {
    let store = makeSUT {
      $0.breedAPIService.fetchBreedImages = { _, _ in throw HttpError.networkUnavailable }
    }

    await store.send(.view(.onAppear))
  }

  func testPhotoTapped_PresentsPhoto() async {
    let store = makeSUT()

    await store.send(.view(.photoTapped(id: "2"))) {
      $0.route = .photo(id: "2")
    }

    await store.send(.route(.dismiss)) {
      $0.route = nil
    }
  }

  func testPhotoImageIds_FullGallery_ShowsTwoRows() {
    var state = BreedDetailsFeature.State(breed: TestsSeeds.breedSeeds[0])
    state.galleryImages = (2...6).map { CatImage(id: "\($0)", url: "") }

    XCTAssertEqual(state.photoImageIds, ["1", "2", "3", "4", "5", "6"])
  }

  func testPhotoImageIds_PartialRow_RoundsDown() {
    var state = BreedDetailsFeature.State(breed: TestsSeeds.breedSeeds[0])
    state.galleryImages = (2...4).map { CatImage(id: "\($0)", url: "") }

    XCTAssertEqual(state.photoImageIds, ["1", "2", "3"])
  }

  func testOnAppear_WithLoadedGallery_DoesNotRefetch() async {
    var state = BreedDetailsFeature.State(breed: TestsSeeds.breedSeeds[0])
    state.galleryImages = [CatImage(id: "2", url: "")]

    let store = TestStore(initialState: state) {
      BreedDetailsFeature()
    }

    await store.send(.view(.onAppear))
  }
}

extension BreedDetailsFeatureTests {
  private func makeSUT(
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> TestStoreOf<BreedDetailsFeature> {
    TestStore(
      initialState: BreedDetailsFeature.State(breed: TestsSeeds.breedSeeds[0])
    ) {
      BreedDetailsFeature()
    } withDependencies: {
      $0.favoritesClient.setFavorite = { _, _ in }

      dependencies(&$0)
    }
  }
}
