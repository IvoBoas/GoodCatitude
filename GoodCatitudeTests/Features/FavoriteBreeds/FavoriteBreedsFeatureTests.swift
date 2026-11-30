//
//  FavoriteBreedsFeatureTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import XCTest
@testable import GoodCatitude

@MainActor
final class FavoriteBreedsFeatureTests: XCTestCase {
  func testOnAppear_WhenHasBreeds() async {
    let store = makeSUT(favoriteBreeds: TestsSeeds.breedSeeds)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WhenIsLoading() async {
    let store = makeSUT(isLoading: true)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WhenBreedsEmpty() async {
    let breeds = TestsSeeds.breedSeeds
    let store = makeSUT(fetchedFavoriteBreeds: breeds)

    await store.send(.view(.onAppear)) {
      $0.isLoading = true
    }

    await store.receive(.internal(.favoritesLoaded(breeds))) {
      $0.isLoading = false
      $0.breeds = breeds.sorted { $0.name < $1.name }
    }

    await store.receive(.delegate(.didUpdateFavorites(breeds.sorted { $0.name < $1.name })))

    await store.finish()
  }

  func testToggleFavorite_AddedFavorite() async {
    let favorite = CatBreed(id: "1", name: "Bengal", isFavorite: true)
    let new = CatBreed(id: "2", name: "Siamese", isFavorite: true)
    let updatedFavorite = LockIsolated<(String, Bool)?>(nil)
    let store = makeSUT(favoriteBreeds: [favorite], fetchedFavoriteBreeds: [favorite, new]) {
      $0.breedStorageService.setFavorite = { id, isFavorite in updatedFavorite.setValue((id, isFavorite)) }
    }

    await store.send(.view(.favoriteTapped(id: "2", isFavorite: true))) {
      $0.isLoading = true
    }

    await store.receive(.internal(.favoritesLoaded([favorite, new]))) {
      $0.isLoading = false
      $0.breeds = [favorite, new]
    }

    await store.receive(.delegate(.didUpdateFavorites([favorite, new])))

    await store.finish()

    XCTAssertEqual(updatedFavorite.value?.0, "2")
    XCTAssertEqual(updatedFavorite.value?.1, true)
  }

  func testToggleFavorite_RemovedFavorite() async {
    let favorite = CatBreed(id: "1", name: "Bengal", isFavorite: true)
    let removed = CatBreed(id: "2", name: "Siamese", isFavorite: true)
    let store = makeSUT(favoriteBreeds: [favorite, removed], fetchedFavoriteBreeds: [favorite])

    await store.send(.view(.favoriteTapped(id: "2", isFavorite: false)))

    await store.receive(.internal(.favoritesLoaded([favorite]))) {
      $0.breeds = [favorite]
    }

    await store.receive(.delegate(.didUpdateFavorites([favorite])))

    await store.finish()
  }

  func testBreedTapped_PushesDetails() async {
    let breeds = TestsSeeds.breedSeeds
    let store = makeSUT(favoriteBreeds: breeds)

    await store.send(.view(.breedTapped(id: breeds[0].id))) {
      $0.path.append(.details(BreedDetailsFeature.State(breed: breeds[0])))
    }
  }

  func testBreedTapped_WithNonMatchingId() async {
    let store = makeSUT(favoriteBreeds: TestsSeeds.breedSeeds)

    await store.send(.view(.breedTapped(id: "missing")))
  }
}

extension FavoriteBreedsFeatureTests {
  private func makeSUT(
    favoriteBreeds: [CatBreed] = [],
    isLoading: Bool = false,
    fetchedFavoriteBreeds: [CatBreed] = TestsSeeds.breedSeeds,
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> TestStoreOf<FavoriteBreedsFeature> {
    TestStore(
      initialState: FavoriteBreedsFeature.State(
        breeds: favoriteBreeds,
        isLoading: isLoading
      )
    ) {
      FavoriteBreedsFeature()
    } withDependencies: {
      $0.breedStorageService.fetchFavorites = { fetchedFavoriteBreeds }
      $0.breedStorageService.setFavorite = { _, _ in }

      dependencies(&$0)
    }
  }
}
