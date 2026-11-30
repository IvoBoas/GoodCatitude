//
//  BreedSearchFeatureTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import SwiftUI
import XCTest
@testable import GoodCatitude

@MainActor
final class BreedSearchFeatureTests: XCTestCase {
  func testOnAppear_AlreadyHasData() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeeds)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WasSearching() async {
    let (store, _) = makeSUT(searchQuery: "some query")

    await store.send(.view(.onAppear))
  }

  func testOnAppear_FetchesFirstPage() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT()

    await store.send(.view(.onAppear)) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testFetchNextPage_EmptyResult() async {
    let (store, _) = makeSUT {
      $0.breedAPIService.fetchBreeds = { _, _ in [] }
    }

    await store.send(.view(.onAppear)) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded([]))) {
      $0.loading = nil
      $0.pagination.hasMorePages = false
    }

    await store.finish()
  }

  func testFetchNextPage_FullPage_KeepsMorePages() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT(pagination: BreedSearchFeature.Pagination(limit: breeds.count))

    await store.send(.view(.onAppear)) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testFetchNextPage_RemoteFailure_FallsBackToStoredBreeds() async {
    let error = HttpError.networkUnavailable
    let failure = FailureType(error: error)
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT {
      $0.breedAPIService.fetchBreeds = { _, _ in throw error }
    }

    await store.send(.view(.onAppear)) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageFailed(failure))) {
      $0.alert = AlertState { TextState(failure.message) }
      $0.pagination.source = .local
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testFetchNextPage_IsAlreadyLoading() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeeds, loading: .page)

    await store.send(.view(.breedAppeared(id: "2")))
  }

  func testFetchNextPage_NoMorePages() async {
    let (store, _) = makeSUT(
      breeds: TestsSeeds.breedSeeds,
      pagination: BreedSearchFeature.Pagination(hasMorePages: false)
    )

    await store.send(.view(.breedAppeared(id: "2")))
  }

  func testPageLoaded_StoresBreeds() async {
    let breeds = TestsSeeds.breedSeeds
    let storedBreeds = LockIsolated<[CatBreed]>([])
    let (store, _) = makeSUT {
      $0.breedStorageService.saveBreeds = { breeds in storedBreeds.setValue(breeds) }
    }

    await store.send(.view(.onAppear)) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
      $0.breeds = breeds
    }

    await store.finish()

    XCTAssertEqual(storedBreeds.value, breeds)
  }

  func testReload_SearchQueryIsEmpty() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT(
      breeds: TestsSeeds.breedSeeds,
      pagination: BreedSearchFeature.Pagination(page: 3, hasMorePages: false)
    )

    await store.send(.view(.reload)) {
      $0.breeds = []
      $0.pagination = BreedSearchFeature.Pagination()
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testReload_SearchQueryHasValue() async {
    let siamese = TestsSeeds.breedSeeds[1]
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeeds, searchQuery: "siam")

    await store.send(.view(.reload)) {
      $0.breeds = []
      $0.loading = .search
    }

    await store.receive(.internal(.searchLoaded([siamese]))) {
      $0.loading = nil
      $0.breeds = [siamese]
    }

    await store.finish()
  }

  func testSearch_RemoteFailure_FallsBackToStoredBreeds() async {
    let error = HttpError.networkUnavailable
    let failure = FailureType(error: error)
    let bengal = TestsSeeds.breedSeeds[0]
    let (store, _) = makeSUT(searchQuery: "beng") {
      $0.breedAPIService.searchBreeds = { _ in throw error }
    }

    await store.send(.view(.reload)) {
      $0.loading = .search
    }

    await store.receive(.internal(.searchFailed(query: "beng", failure))) {
      $0.alert = AlertState { TextState(failure.message) }
    }

    await store.receive(.internal(.searchLoaded([bengal]))) {
      $0.loading = nil
      $0.breeds = [bengal]
    }

    await store.finish()
  }

  func testBreedAppeared_WithMatchingId() async {
    let breed = CatBreed(id: "0", name: "Persian")
    let (store, _) = makeSUT(breeds: [breed])

    await store.send(.view(.breedAppeared(id: "0"))) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(TestsSeeds.breedSeeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
      $0.breeds = [breed] + TestsSeeds.breedSeeds
    }

    await store.finish()
  }

  func testBreedAppeared_WithNonMatchingId() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeeds)

    await store.send(.view(.breedAppeared(id: "missing")))
  }

  func testBreedAppeared_WithinPrefetchThreshold_FetchesNextPage() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT(breeds: breeds)

    await store.send(.view(.breedAppeared(id: breeds[0].id))) {
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
    }

    await store.finish()
  }

  func testBreedAppeared_OutsidePrefetchThreshold() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT(
      breeds: breeds,
      pagination: BreedSearchFeature.Pagination(prefetchThreshold: 1)
    )

    await store.send(.view(.breedAppeared(id: breeds[0].id)))
  }

  func testBreedAppeared_WhileSearching() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT(breeds: breeds, searchQuery: "beng")

    await store.send(.view(.breedAppeared(id: breeds[0].id)))
  }

  func testFavoriteTapped_UpdatesBreedAndNotifiesParent() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeeds)

    await store.send(.view(.favoriteTapped(id: "1", isFavorite: true))) {
      $0.breeds[0].isFavorite = true
    }

    await store.receive(.delegate(.didToggleFavorite(id: "1", isFavorite: true)))

    await store.finish()
  }

  func testBreedTapped_PushesDetails() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, _) = makeSUT(breeds: breeds)

    await store.send(.view(.breedTapped(id: breeds[0].id))) {
      $0.path.append(.details(BreedDetailsFeature.State(breed: breeds[0])))
    }
  }

  func testBreedTapped_WithNonMatchingId() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeeds)

    await store.send(.view(.breedTapped(id: "missing")))
  }

  func testSearchQueryBinding_EmptyQuery() async {
    let breeds = TestsSeeds.breedSeeds
    let (store, clock) = makeSUT(
      breeds: TestsSeeds.breedSeeds,
      searchQuery: "some query"
    )

    await store.send(.binding(.set(\.searchQuery, ""))) {
      $0.searchQuery = ""
    }

    await clock.advance(by: .milliseconds(150))

    await store.receive(.internal(.searchQueryDebounced)) {
      $0.breeds = []
      $0.loading = .page
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.loading = nil
      $0.pagination.page = 1
      $0.pagination.hasMorePages = false
      $0.breeds = breeds
    }

    await store.finish()
  }
}

extension BreedSearchFeatureTests {
  private func makeSUT(
    breeds: [CatBreed] = [],
    searchQuery: String = "",
    pagination: BreedSearchFeature.Pagination = BreedSearchFeature.Pagination(),
    loading: BreedSearchFeature.Loading? = nil,
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> (TestStoreOf<BreedSearchFeature>, TestClock<Duration>) {
    let clock = TestClock()

    let store = TestStore(
      initialState: BreedSearchFeature.State(
        breeds: breeds,
        searchQuery: searchQuery,
        pagination: pagination,
        loading: loading
      )
    ) {
      BreedSearchFeature()
    } withDependencies: {
      $0.continuousClock = clock
      $0.breedAPIService.fetchBreeds = { _, _ in TestsSeeds.breedSeeds }
      $0.breedAPIService.searchBreeds = { query in TestsSeeds.breedSeeds.matching(query) }
      $0.breedStorageService.fetchBreeds = { _, _ in TestsSeeds.breedSeeds }
      $0.breedStorageService.searchBreeds = { query in TestsSeeds.breedSeeds.matching(query) }
      $0.breedStorageService.saveBreeds = { _ in }

      dependencies(&$0)
    }

    return (store, clock)
  }
}

private extension Array where Element == CatBreed {
  func matching(_ query: String) -> Self {
    filter { $0.name.lowercased().contains(query.lowercased()) }
  }
}
