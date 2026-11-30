//
//  BreedSearchFeatureTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import XCTest
import ComposableArchitecture
@testable import GoodCatitude

final class BreedSearchFeatureTests: XCTestCase {

  func testOnAppear_AlreadyHasData() async {
    let (store, _) = await makeSUT(breeds: TestsSeeds.breedSeedsRemote)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WasSearching() async {
    let (store, _) = await makeSUT(searchQuery: "some query")

    await store.send(.view(.onAppear))
  }

  func testOnAppear_IsStarting() async {
    let (store, _) = await makeSUT()

    await store.send(.view(.onAppear))
    await store.receive(.fetchBreeds(.view(.fetchNextPage))) { state in
      state.fetchBreedsState.isLoading = true
    }

    await MainActor.run { store.exhaustivity = .off }
  }

  func testReload_SearchQueryIsEmpty() async {
    let (store, _) = await makeSUT(
      searchQuery: "",
      fetchState: FetchBreedsDomain.State(
        currentPage: 3,
        hasMorePages: false
      )
    )

    await store.send(.view(.reload))
    await store.receive(.fetchBreeds(.view(.resetPagination))) { state in
      state.fetchBreedsState.isLoading = false
      state.fetchBreedsState.hasMorePages = true
      state.fetchBreedsState.currentPage = 0
    }

    await store.receive(.fetchBreeds(.view(.fetchNextPage))) { state in
      state.fetchBreedsState.isLoading = true
    }

    await MainActor.run { store.exhaustivity = .off }
  }

  func testReload_SearchQueryHasValue() async {
    let (store, _) = await makeSUT(searchQuery: "Siamese")

    await store.send(.view(.reload))
    await store.receive(.fetchBreeds(.view(.resetPagination)))
    await store.receive(.searchBreeds(.view(.searchBreed("Siamese")))) { state in
      state.searchBreedsState.isLoading = true
    }

    await MainActor.run { store.exhaustivity = .off }
  }

  func testBreedAppeared_WithEmptyBreeds() async {
    let (store, _) = await makeSUT()

    await store.send(.view(.breedAppeared(id: "1")))
    await store.receive(\.fetchBreeds.view.fetchNextPage) { state in
      state.fetchBreedsState.isLoading = true
    }

    await MainActor.run { store.exhaustivity = .off }

    let breeds = TestsSeeds.breedSeedsLoading

    await store.receive(.fetchBreeds(.delegate(.didFetchBreeds(breeds))))

    for breed in breeds {
      await store.receive(.fetchImage(.view(.fetchImage(breed.id, breed.id))))
    }

    await store.receive(.localStorage(.view(.storeBreeds(breeds))))
  }

  func testBreedAppeared_WithMatchingId() async {
    let breed = CatBreed(id: "0", name: "Persian", image: .remote("0", "0"))
    let (store, _) = await makeSUT(breeds: [breed])

    await store.send(.view(.breedAppeared(id: "0")))
    await store.receive(.fetchBreeds(.view(.fetchNextPage))) { state in
      state.fetchBreedsState.isLoading = true
    }

    await MainActor.run { store.exhaustivity = .off }

    let breeds = TestsSeeds.breedSeedsLoading
    await store.receive(.fetchBreeds(.delegate(.didFetchBreeds(breeds)))) { state in
      state.breeds = [breed] + TestsSeeds.breedSeedsLoading
    }
  }

  func testBreedAppeared_WithNonMatchingId() async {
    let (store, _) = await makeSUT(breeds: TestsSeeds.breedSeedsLoading)

    await store.send(.view(.breedAppeared(id: "1")))
  }

  func testFavouriteTapped_UpdatesBreedAndNotifiesParent() async {
    let (store, _) = await makeSUT(breeds: TestsSeeds.breedSeedsRemote)

    await store.send(.view(.favouriteTapped(id: "1", isFavourite: true))) { state in
      state.breeds[0].isFavourite = true
    }

    await store.receive(.delegate(.didToggleFavourite(id: "1", isFavourite: true)))
  }

  func testSearchQueryBinding_EmptyQuery() async {
    let (store, clock) = await makeSUT(
      breeds: TestsSeeds.breedSeedsRemote,
      searchQuery: "some query"
    )

    await store.send(.binding(.set(\.searchQuery, ""))) { state in
      state.searchQuery = ""
    }

    await clock.advance(by: .milliseconds(150))

    await store.receive(.internal(.searchQueryDebounced)) { state in
      state.breeds = []
    }

    await store.receive(.fetchBreeds(.view(.resetPagination)))

    await store.receive(.fetchBreeds(.view(.fetchNextPage))) { state in
      state.fetchBreedsState.isLoading = true
    }

    await MainActor.run { store.exhaustivity = .off }
  }

}

extension BreedSearchFeatureTests {

  private func makeSUT(
    breeds: [CatBreed] = [],
    searchQuery: String = "",
    fetchState: FetchBreedsDomain.State = FetchBreedsDomain.State()
  ) async -> (TestStoreOf<BreedSearchFeature>, TestClock<Duration>) {
    let breedSearchEnvironment = BreedSearchEnvironment(
      fetchBreeds: { _, _ in return .success(TestsSeeds.breedSeedsLoading) },
      fetchLocalBreeds: { _, _ in return TestsSeeds.breedSeedsLoading },
      searchBreeds: { query in
        return .success(TestsSeeds.breedSeedsLoading.filter { $0.name.lowercased().contains(query) })
      },
      searchBreedsLocally: { query in
        return TestsSeeds.breedSeedsLoading.filter { $0.name.lowercased().contains(query) }
      },
      storeBreedsLocally: { _ in return .success }
    )

    let fetchImageEnvironment = FetchImageEnvironment(
      fetchImageInfo: { id in return .success(.remote(id, id)) },
      storeImageLocally: { _, _ in return },
      loadLocalImage: { _ in return Data([0x01, 0x02, 0x03]) },
      fetchRemoteImageData: { _ in return .success(Data([0x01, 0x02, 0x03])) }
    )

    let clock = TestClock()

    return await (TestStore(
      initialState: BreedSearchFeature.State(
        breeds: breeds,
        searchQuery: searchQuery,
        fetchBreedsState: fetchState
      )
    ) { BreedSearchFeature() } withDependencies: { dependencies in
      dependencies.breedSearchEnvironment = breedSearchEnvironment
      dependencies.fetchImageEnvironment = fetchImageEnvironment
      dependencies.favouriteBreedsEnvironment = .preview
      dependencies.continuousClock = clock
      dependencies.persistentContainer = PersistenceController(inMemory: true).container
      dependencies.catBreedCrud = CatBreedCrud()
    }, clock)
  }

}
