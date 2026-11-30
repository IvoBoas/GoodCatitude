//
//  FetchBreedsDomainTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import XCTest
import ComposableArchitecture
@testable import GoodCatitude

final class FetchBreedsDomainTests: XCTestCase {

  func testResetPagination() async {
    let store = await makeSUT(
      currentPage: 1,
      hasMorePages: false,
      isLoading: false
    )

    await store.send(.view(.resetPagination)) {
      $0.currentPage = 0
      $0.hasMorePages = true
      $0.isLoading = false
    }
  }

  func testFetchNextPage_Success() async {
    let store = await makeSUT()
    let breeds = TestsSeeds.breedSeedsLoading

    await store.send(.view(.fetchNextPage)) {
      $0.isLoading = true
    }

    await store.receive(.internal(.breedsLoaded(.success(breeds)))) { state in
      state.isLoading = false
      state.currentPage = 1
    }

    await store.receive(.delegate(.didFetchBreeds(breeds)))
  }

  func testHandleBreedsResponse_EmptyResult() async {
    let store = await makeSUT { return .success([]) }

    await store.send(.view(.fetchNextPage)) { state in
      state.isLoading = true
    }

    await store.receive(.internal(.breedsLoaded(.success([])))) { state in
      state.isLoading = false
      state.hasMorePages = false
    }
  }

  func testHandleBreedsResponse_Failure() async {
    let error = BreedSearchFeature.BreedSearchError.fetchBreedsFailed(.networkUnavailable)
    let failure = BreedSearchFailureMessageHelper.makeFailure(for: error)

    let store = await makeSUT { return .failure(error) }

    await store.send(.view(.fetchNextPage)) { state in
      state.isLoading = true
    }

    await store.receive(.internal(.breedsLoaded(.failure(error)))) { state in
      state.fetchingLocal = true
    }

    await store.receive(.delegate(.didFail(failure)))

    let breeds = TestsSeeds.breedSeedsLoading
    await store.receive(.internal(.localBreedsLoaded(breeds))) { state in
      state.isLoading = false
      state.currentPage = 1
    }

    await store.receive(.delegate(.didFetchBreeds(breeds)))
  }

  func testFetchNextPage_IsAlreadyLoading() async {
    let store = await makeSUT(isLoading: true)

    await store.send(.view(.fetchNextPage))
  }

  func testFetchNextPage_NoMorePages() async {
    let store = await makeSUT(hasMorePages: false)

    await store.send(.view(.fetchNextPage))
  }

}

extension FetchBreedsDomainTests {

  private func makeSUT(
    currentPage: Int = 0,
    hasMorePages: Bool = true,
    isLoading: Bool = false,
    fetchingLocal: Bool = false,
    fetchBreeds: (() -> Result<[CatBreed], BreedSearchFeature.BreedSearchError>)? = nil
  ) async -> TestStoreOf<FetchBreedsDomain> {
    let breedSearchEnvironment = BreedSearchEnvironment(
      fetchBreeds: { _, _ in
        if let fetchBreeds {
          return fetchBreeds()
        }

        return .success(TestsSeeds.breedSeedsLoading)
      },
      fetchLocalBreeds: { _, _ in
        return TestsSeeds.breedSeedsLoading
      },
      searchBreeds: { query in
        return .success(TestsSeeds.breedSeedsLoading.filter { $0.name.lowercased().contains(query) })
      },
      searchBreedsLocally: { query in
        return TestsSeeds.breedSeedsLoading.filter { $0.name.lowercased().contains(query) }
      },
      storeBreedsLocally: { _ in return .success }
    )

    return await TestStore(
      initialState: FetchBreedsDomain.State(
        currentPage: currentPage,
        hasMorePages: hasMorePages,
        isLoading: isLoading,
        fetchingLocal: fetchingLocal
      )
    ) { FetchBreedsDomain() } withDependencies: { dependencies in
      dependencies.breedSearchEnvironment = breedSearchEnvironment
      dependencies.persistentContainer = PersistenceController(inMemory: true).container
      dependencies.catBreedCrud = CatBreedCrud()
      dependencies.favouriteBreedsEnvironment = .preview
      dependencies.fetchImageEnvironment = .preview
    }
  }

}
