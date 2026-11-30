//
//  BreedAPIService.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import Foundation

@DependencyClient
struct BreedAPIService: Sendable {
  var fetchBreeds: @Sendable (_ page: Int, _ limit: Int) async throws -> [CatBreed]
  var searchBreeds: @Sendable (_ query: String) async throws -> [CatBreed]
}

extension DependencyValues {
  var breedAPIService: BreedAPIService {
    get { self[BreedAPIService.self] }
    set { self[BreedAPIService.self] = newValue }
  }
}

// MARK: Live
extension BreedAPIService: DependencyKey {
  static let liveValue = Self(
    fetchBreeds: { page, limit in
      let responses: [CatBreedResponse] = try await HttpClient.getRequest(
        endpoint: .breeds(page: page, limit: limit)
      ).get()

      return await Self.markFavourites(responses)
    },
    searchBreeds: { query in
      let responses: [CatBreedResponse] = try await HttpClient.getRequest(
        endpoint: .searchBreeds(query: query)
      ).get()

      return await Self.markFavourites(responses)
    }
  )

  static let testValue = Self()

  private static func markFavourites(_ responses: [CatBreedResponse]) async -> [CatBreed] {
    @Dependency(\.breedStorageService) var breedStorageService

    let favouriteIds = Set(await breedStorageService.fetchFavourites().map(\.id))

    return responses.map { CatBreed(from: $0, isFavourite: favouriteIds.contains($0.id)) }
  }
}

// MARK: Preview
#if DEBUG
extension BreedAPIService {
  static let previewValue = Self(
    fetchBreeds: { page, limit in .mocks(page: page, limit: limit) },
    searchBreeds: { query in .mocks(matching: query) }
  )
}
#endif
