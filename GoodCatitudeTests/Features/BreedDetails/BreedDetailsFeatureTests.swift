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
}

extension BreedDetailsFeatureTests {
  private func makeSUT(
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> TestStoreOf<BreedDetailsFeature> {
    TestStore(
      initialState: BreedDetailsFeature.State(breed: TestsSeeds.breedSeedsRemote[0])
    ) {
      BreedDetailsFeature()
    } withDependencies: {
      $0.breedStorageService.setFavorite = { _, _ in }

      dependencies(&$0)
    }
  }
}
