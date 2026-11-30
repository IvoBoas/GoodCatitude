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

  func testFavouriteTapped_Success() async {
    let store = makeSUT()

    await store.send(.view(.favouriteTapped)) {
      $0.breed.isFavourite = true
    }

    await store.receive(.delegate(.didUpdateFavourite))
  }

  func testFavouriteTapped_Failure() async {
    let error = CrudError.saveChangesFailed
    let store = makeSUT {
      $0.breedStorageService.setFavourite = { _, _ in throw error }
    }

    await store.send(.view(.favouriteTapped)) {
      $0.breed.isFavourite = true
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
      $0.breedStorageService.setFavourite = { _, _ in }

      dependencies(&$0)
    }
  }

}
