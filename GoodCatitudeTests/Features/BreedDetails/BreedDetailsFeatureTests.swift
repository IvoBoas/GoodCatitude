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
  func testFavoriteTapped_Success() async {
    let store = makeSUT()

    await store.send(.view(.favoriteTapped)) {
      $0.breed.isFavorite = true
    }

    await store.receive(.delegate(.didUpdateFavorite))
  }

  func testFavoriteTapped_Failure() async {
    let error = CrudError.saveChangesFailed
    let store = makeSUT {
      $0.breedStorageService.setFavorite = { _, _ in throw error }
    }

    await store.send(.view(.favoriteTapped)) {
      $0.breed.isFavorite = true
    }

    await store.receive(.delegate(.didFail(FailureType(error: error))))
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
      $0.breedStorageService.setFavorite = { _, _ in }

      dependencies(&$0)
    }
  }
}
