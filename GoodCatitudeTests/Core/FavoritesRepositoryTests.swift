//
//  FavoritesRepositoryTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import XCTest
@testable import GoodCatitude

final class FavoritesRepositoryTests: XCTestCase {
  private let bengal = CatBreed(id: "1", name: "Bengal", isFavorite: true)
  private let siamese = CatBreed(id: "2", name: "Siamese", isFavorite: true)
  private let persian = CatBreed(id: "3", name: "Persian", isFavorite: true)

  func testSubscribe_EmitsStoredFavoritesSortedByName() async {
    let repository = makeSUT(storedFavorites: [siamese, bengal])
    var iterator = await repository.subscribe().makeAsyncIterator()

    let favorites = await iterator.next()

    XCTAssertEqual(favorites, [bengal, siamese])
  }

  func testSubscribe_AfterLoad_EmitsCurrentFavoritesImmediately() async throws {
    let repository = makeSUT()
    try await repository.setFavorite(bengal, isFavorite: true)

    var iterator = await repository.subscribe().makeAsyncIterator()

    let favorites = await iterator.next()

    XCTAssertEqual(favorites, [bengal])
  }

  func testSetFavorite_PersistsAndBroadcastsToAllSubscribers() async throws {
    let writes = LockIsolated<[String: Bool]>([:])
    let repository = makeSUT(writes: writes)
    var first = await repository.subscribe().makeAsyncIterator()
    var second = await repository.subscribe().makeAsyncIterator()

    _ = await first.next()
    _ = await second.next()

    var newFavorite = bengal
    newFavorite.isFavorite = false
    try await repository.setFavorite(newFavorite, isFavorite: true)

    let firstFavorites = await first.next()
    let secondFavorites = await second.next()

    XCTAssertEqual(firstFavorites, [bengal])
    XCTAssertEqual(secondFavorites, [bengal])
    XCTAssertEqual(writes.value, ["1": true])
  }

  func testSetFavorite_RapidRemovals_RemovesBoth() async throws {
    let writes = LockIsolated<[String: Bool]>([:])
    let repository = makeSUT(storedFavorites: [bengal, siamese, persian], writes: writes)
    var iterator = await repository.subscribe().makeAsyncIterator()

    _ = await iterator.next()

    async let removeBengal: Void = repository.setFavorite(bengal, isFavorite: false)
    async let removeSiamese: Void = repository.setFavorite(siamese, isFavorite: false)
    _ = try await (removeBengal, removeSiamese)

    let favorites = await iterator.next()

    XCTAssertEqual(favorites, [persian])
    XCTAssertEqual(writes.value, ["1": false, "2": false])
  }

  func testSetFavorite_StorageFailure_RevertsAndThrows() async {
    let repository = makeSUT(storedFavorites: [bengal], failingWrites: true)
    var iterator = await repository.subscribe().makeAsyncIterator()

    _ = await iterator.next()

    do {
      try await repository.setFavorite(bengal, isFavorite: false)
      XCTFail("Expected setFavorite to throw")
    } catch {
      XCTAssertEqual(error as? CrudError, .saveChangesFailed)
    }

    let favorites = await iterator.next()

    XCTAssertEqual(favorites, [bengal])
  }
}

extension FavoritesRepositoryTests {
  private func makeSUT(
    storedFavorites: [CatBreed] = [],
    writes: LockIsolated<[String: Bool]> = LockIsolated([:]),
    failingWrites: Bool = false
  ) -> FavoritesRepository {
    var storage = BreedStorageService()
    storage.fetchFavorites = { storedFavorites }
    storage.setFavorite = { breed, isFavorite in
      if failingWrites {
        throw CrudError.saveChangesFailed
      }

      writes.withValue { $0[breed.id] = isFavorite }
    }

    return FavoritesRepository(storage: storage)
  }
}
