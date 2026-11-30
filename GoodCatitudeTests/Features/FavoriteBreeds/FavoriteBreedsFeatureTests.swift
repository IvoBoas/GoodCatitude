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
  func testTask_ShowsFavoritesFromClient() async {
    let favorites = TestsSeeds.breedSeeds
    let (stream, continuation) = AsyncStream.makeStream(of: [CatBreed].self)
    let store = makeSUT {
      $0.favoritesClient.favorites = { stream }
    }

    let task = await store.send(.view(.task))

    continuation.yield(favorites)

    await store.receive(.internal(.favoritesChanged(favorites))) {
      $0.isLoading = false
      $0.breeds = favorites
    }

    continuation.yield([favorites[1]])

    await store.receive(.internal(.favoritesChanged([favorites[1]]))) {
      $0.breeds = [favorites[1]]
    }

    await task.cancel()
  }

  func testFavoriteTapped_SetsFavoriteThroughClient() async {
    let breeds = TestsSeeds.breedSeeds
    let updatedFavorite = LockIsolated<(String, Bool)?>(nil)
    let store = makeSUT(favoriteBreeds: breeds) {
      $0.favoritesClient.setFavorite = { breed, isFavorite in updatedFavorite.setValue((breed.id, isFavorite)) }
    }

    await store.send(.view(.favoriteTapped(id: "2", isFavorite: false)))

    await store.finish()

    XCTAssertEqual(updatedFavorite.value?.0, "2")
    XCTAssertEqual(updatedFavorite.value?.1, false)
  }

  func testFavoriteTapped_Failure_ShowsAlert() async {
    let failure = FailureType(error: CrudError.saveChangesFailed)
    let store = makeSUT(favoriteBreeds: TestsSeeds.breedSeeds) {
      $0.favoritesClient.setFavorite = { _, _ in throw CrudError.saveChangesFailed }
    }

    await store.send(.view(.favoriteTapped(id: "2", isFavorite: false)))

    await store.receive(.internal(.favoriteFailed(failure))) {
      $0.alert = AlertState { TextState(failure.message) }
    }
  }

  func testFavoriteTapped_WithNonMatchingId() async {
    let store = makeSUT(favoriteBreeds: TestsSeeds.breedSeeds)

    await store.send(.view(.favoriteTapped(id: "missing", isFavorite: false)))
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
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> TestStoreOf<FavoriteBreedsFeature> {
    TestStore(
      initialState: FavoriteBreedsFeature.State(
        breeds: favoriteBreeds,
        isLoading: favoriteBreeds.isEmpty
      )
    ) {
      FavoriteBreedsFeature()
    } withDependencies: {
      dependencies(&$0)
    }
  }
}
