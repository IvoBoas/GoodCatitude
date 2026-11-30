//
//  FavouriteBreedsFeatureTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import XCTest
@testable import GoodCatitude

@MainActor
final class FavouriteBreedsFeatureTests: XCTestCase {

  func testOnAppear_WhenHasBreeds() async {
    let store = makeSUT(favouriteBreeds: TestsSeeds.breedSeedsRemote)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WhenIsLoading() async {
    let store = makeSUT(isLoading: true)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WhenBreedsEmpty() async {
    let breeds = TestsSeeds.breedSeedsRemote
    let store = makeSUT(fetchedFavouriteBreeds: breeds)

    await store.send(.view(.onAppear)) {
      $0.isLoading = true
    }

    await store.receive(.internal(.favouritesLoaded(breeds))) {
      $0.isLoading = false
      $0.breeds = breeds.sorted { $0.name < $1.name }
    }

    await store.receive(.delegate(.didUpdateFavourites(breeds.sorted { $0.name < $1.name })))

    await store.finish()
  }

  func testReloadFavourites_LoadsImages() async {
    let breed = CatBreed(id: "1", name: "Bengal", isFavourite: true, image: .loading)
    let data = Data([0x01, 0x02, 0x03])
    let store = makeSUT(fetchedFavouriteBreeds: [breed]) {
      $0.imageService.loadImage = { imageId in .local(imageId, data) }
    }

    await store.send(.view(.reload)) {
      $0.isLoading = true
    }

    await store.receive(.internal(.favouritesLoaded([breed]))) {
      $0.isLoading = false
      $0.breeds = [breed]
    }

    await store.receive(.delegate(.didUpdateFavourites([breed])))

    await store.receive(.internal(.imageLoaded(breedId: "1", .local("1", data)))) {
      $0.breeds[0].image = .local("1", data)
    }

    await store.finish()
  }

  func testToggleFavourite_AddedFavourite() async {
    let favourite = CatBreed(id: "1", name: "Bengal", isFavourite: true, image: .loading)
    let new = CatBreed(id: "2", name: "Siamese", isFavourite: true, image: .loading)
    let updatedFavourite = LockIsolated<(String, Bool)?>(nil)
    let store = makeSUT(favouriteBreeds: [favourite], fetchedFavouriteBreeds: [favourite, new]) {
      $0.breedStorageService.setFavourite = { id, isFavourite in updatedFavourite.setValue((id, isFavourite)) }
    }

    await store.send(.view(.favouriteTapped(id: "2", isFavourite: true))) {
      $0.isLoading = true
    }

    await store.receive(.internal(.favouritesLoaded([favourite, new]))) {
      $0.isLoading = false
      $0.breeds = [favourite, new]
    }

    await store.receive(.delegate(.didUpdateFavourites([favourite, new])))

    await store.finish()

    XCTAssertEqual(updatedFavourite.value?.0, "2")
    XCTAssertEqual(updatedFavourite.value?.1, true)
  }

  func testToggleFavourite_RemovedFavourite() async {
    let favourite = CatBreed(id: "1", name: "Bengal", isFavourite: true, image: .loading)
    let removed = CatBreed(id: "2", name: "Siamese", isFavourite: true, image: .loading)
    let store = makeSUT(favouriteBreeds: [favourite, removed], fetchedFavouriteBreeds: [favourite])

    await store.send(.view(.favouriteTapped(id: "2", isFavourite: false)))

    await store.receive(.internal(.favouritesLoaded([favourite]))) {
      $0.breeds = [favourite]
    }

    await store.receive(.delegate(.didUpdateFavourites([favourite])))

    await store.finish()
  }

}

extension FavouriteBreedsFeatureTests {

  private func makeSUT(
    favouriteBreeds: [CatBreed] = [],
    isLoading: Bool = false,
    fetchedFavouriteBreeds: [CatBreed] = TestsSeeds.breedSeedsRemote,
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> TestStoreOf<FavouriteBreedsFeature> {
    TestStore(
      initialState: FavouriteBreedsFeature.State(
        breeds: favouriteBreeds,
        isLoading: isLoading
      )
    ) {
      FavouriteBreedsFeature()
    } withDependencies: {
      $0.breedStorageService.fetchFavourites = { fetchedFavouriteBreeds }
      $0.breedStorageService.setFavourite = { _, _ in }
      $0.imageService.loadImage = { _ in throw HttpError.unknown }

      dependencies(&$0)
    }
  }

}
