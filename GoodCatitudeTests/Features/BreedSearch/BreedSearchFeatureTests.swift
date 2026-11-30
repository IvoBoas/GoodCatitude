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
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeedsRemote)

    await store.send(.view(.onAppear))
  }

  func testOnAppear_WasSearching() async {
    let (store, _) = makeSUT(searchQuery: "some query")

    await store.send(.view(.onAppear))
  }

  func testOnAppear_FetchesFirstPage() async {
    let breeds = TestsSeeds.breedSeedsLoading
    let (store, _) = makeSUT()

    await store.send(.view(.onAppear)) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testFetchNextPage_EmptyResult() async {
    let (store, _) = makeSUT {
      $0.breedAPIService.fetchBreeds = { _, _ in [] }
    }

    await store.send(.view(.onAppear)) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded([]))) {
      $0.pagination.isLoading = false
      $0.pagination.hasMorePages = false
    }

    await store.finish()
  }

  func testFetchNextPage_RemoteFailure_FallsBackToStoredBreeds() async {
    let error = HttpError.networkUnavailable
    let failure = FailureType(error: error)
    let breeds = TestsSeeds.breedSeedsLoading
    let (store, _) = makeSUT {
      $0.breedAPIService.fetchBreeds = { _, _ in throw error }
    }

    await store.send(.view(.onAppear)) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageFailed(failure))) {
      $0.alert = AlertState { TextState(failure.message) }
      $0.pagination.source = .local
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testFetchNextPage_IsAlreadyLoading() async {
    let (store, _) = makeSUT(pagination: BreedSearchFeature.Pagination(isLoading: true))

    await store.send(.view(.breedAppeared(id: "1")))
  }

  func testFetchNextPage_NoMorePages() async {
    let (store, _) = makeSUT(pagination: BreedSearchFeature.Pagination(hasMorePages: false))

    await store.send(.view(.breedAppeared(id: "1")))
  }

  func testPageLoaded_StoresBreeds() async {
    let breeds = TestsSeeds.breedSeedsLoading
    let storedBreeds = LockIsolated<[CatBreed]>([])
    let (store, _) = makeSUT {
      $0.breedStorageService.saveBreeds = { breeds in storedBreeds.setValue(breeds) }
    }

    await store.send(.view(.onAppear)) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = breeds
    }

    await store.finish()

    XCTAssertEqual(storedBreeds.value, breeds)
  }

  func testPageLoaded_LoadsImages() async {
    let breed = CatBreed(id: "1", name: "Bengal", image: .loading)
    let data = Data([0x01, 0x02, 0x03])
    let (store, _) = makeSUT {
      $0.breedAPIService.fetchBreeds = { _, _ in [breed] }
      $0.imageService.loadImage = { imageId in .local(imageId, data) }
    }

    await store.send(.view(.onAppear)) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded([breed]))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = [breed]
    }

    await store.receive(.internal(.imageLoaded(breedId: "1", .local("1", data)))) {
      $0.breeds[0].image = .local("1", data)
    }

    await store.finish()
  }

  func testPageLoaded_BreedWithoutImage_UsesDefaultAvatar() async {
    let breed = CatBreed(
      id: "1",
      name: "Bengal",
      countryCode: nil,
      origin: nil,
      description: nil,
      lifespan: "",
      temperament: "",
      isFavorite: false,
      referenceImageId: nil,
      image: .loading
    )
    let (store, _) = makeSUT {
      $0.breedAPIService.fetchBreeds = { _, _ in [breed] }
    }

    await store.send(.view(.onAppear)) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded([breed]))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = [breed]
    }

    await store.receive(.internal(.imageLoaded(breedId: "1", .assets(.defaultBreedAvatar)))) {
      $0.breeds[0].image = .assets(.defaultBreedAvatar)
    }

    await store.finish()
  }

  func testReload_SearchQueryIsEmpty() async {
    let breeds = TestsSeeds.breedSeedsLoading
    let (store, _) = makeSUT(
      breeds: TestsSeeds.breedSeedsRemote,
      pagination: BreedSearchFeature.Pagination(page: 3, hasMorePages: false)
    )

    await store.send(.view(.reload)) {
      $0.breeds = []
      $0.pagination = BreedSearchFeature.Pagination(isLoading: true)
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = breeds
    }

    await store.finish()
  }

  func testReload_SearchQueryHasValue() async {
    let siamese = TestsSeeds.breedSeedsLoading[1]
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeedsRemote, searchQuery: "siam")

    await store.send(.view(.reload)) {
      $0.breeds = []
      $0.isSearching = true
    }

    await store.receive(.internal(.searchLoaded([siamese]))) {
      $0.isSearching = false
      $0.breeds = [siamese]
    }

    await store.finish()
  }

  func testSearch_RemoteFailure_FallsBackToStoredBreeds() async {
    let error = HttpError.networkUnavailable
    let failure = FailureType(error: error)
    let bengal = TestsSeeds.breedSeedsLoading[0]
    let (store, _) = makeSUT(searchQuery: "beng") {
      $0.breedAPIService.searchBreeds = { _ in throw error }
    }

    await store.send(.view(.reload)) {
      $0.isSearching = true
    }

    await store.receive(.internal(.searchFailed(query: "beng", failure))) {
      $0.alert = AlertState { TextState(failure.message) }
    }

    await store.receive(.internal(.searchLoaded([bengal]))) {
      $0.isSearching = false
      $0.breeds = [bengal]
    }

    await store.finish()
  }

  func testBreedAppeared_WithMatchingId() async {
    let breed = CatBreed(id: "0", name: "Persian", image: .remote("0", "0"))
    let (store, _) = makeSUT(breeds: [breed])

    await store.send(.view(.breedAppeared(id: "0"))) {
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded(TestsSeeds.breedSeedsLoading))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
      $0.breeds = [breed] + TestsSeeds.breedSeedsLoading
    }

    await store.finish()
  }

  func testBreedAppeared_WithNonMatchingId() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeedsLoading)

    await store.send(.view(.breedAppeared(id: "1")))
  }

  func testFavoriteTapped_UpdatesBreedAndNotifiesParent() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeedsRemote)

    await store.send(.view(.favoriteTapped(id: "1", isFavorite: true))) {
      $0.breeds[0].isFavorite = true
    }

    await store.receive(.delegate(.didToggleFavorite(id: "1", isFavorite: true)))

    await store.finish()
  }

  func testBreedTapped_PushesDetails() async {
    let breeds = TestsSeeds.breedSeedsRemote
    let (store, _) = makeSUT(breeds: breeds)

    await store.send(.view(.breedTapped(id: breeds[0].id))) {
      $0.path.append(.details(BreedDetailsFeature.State(breed: breeds[0])))
    }
  }

  func testBreedTapped_WithNonMatchingId() async {
    let (store, _) = makeSUT(breeds: TestsSeeds.breedSeedsRemote)

    await store.send(.view(.breedTapped(id: "missing")))
  }

  func testSearchQueryBinding_EmptyQuery() async {
    let breeds = TestsSeeds.breedSeedsLoading
    let (store, clock) = makeSUT(
      breeds: TestsSeeds.breedSeedsRemote,
      searchQuery: "some query"
    )

    await store.send(.binding(.set(\.searchQuery, ""))) {
      $0.searchQuery = ""
    }

    await clock.advance(by: .milliseconds(150))

    await store.receive(.internal(.searchQueryDebounced)) {
      $0.breeds = []
      $0.pagination.isLoading = true
    }

    await store.receive(.internal(.pageLoaded(breeds))) {
      $0.pagination.isLoading = false
      $0.pagination.page = 1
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
    dependencies: (inout DependencyValues) -> Void = { _ in }
  ) -> (TestStoreOf<BreedSearchFeature>, TestClock<Duration>) {
    let clock = TestClock()

    let store = TestStore(
      initialState: BreedSearchFeature.State(
        breeds: breeds,
        searchQuery: searchQuery,
        pagination: pagination
      )
    ) {
      BreedSearchFeature()
    } withDependencies: {
      $0.continuousClock = clock
      $0.breedAPIService.fetchBreeds = { _, _ in TestsSeeds.breedSeedsLoading }
      $0.breedAPIService.searchBreeds = { query in TestsSeeds.breedSeedsLoading.matching(query) }
      $0.breedStorageService.fetchBreeds = { _, _ in TestsSeeds.breedSeedsLoading }
      $0.breedStorageService.searchBreeds = { query in TestsSeeds.breedSeedsLoading.matching(query) }
      $0.breedStorageService.saveBreeds = { _ in }
      $0.imageService.loadImage = { _ in throw HttpError.unknown }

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
