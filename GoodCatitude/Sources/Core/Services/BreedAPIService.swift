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
  var fetchBreedImages: @Sendable (_ breedId: String, _ limit: Int) async throws -> [CatImage]
}

extension DependencyValues {
  var breedAPIService: BreedAPIService {
    get { self[BreedAPIService.self] }
    set { self[BreedAPIService.self] = newValue }
  }
}

// MARK: Live
extension BreedAPIService: DependencyKey {
  static let liveValue: Self = {
    @Dependency(\.logService) var logService

    return Self(
      fetchBreeds: { page, limit in
        let responses: [CatBreedResponse] = try await HttpClient.getRequest(
          endpoint: .breeds(page: page, limit: limit)
        ).get()

        logService.info(
          "Fetched breeds page \(page) (limit \(limit)) from remote: \(responses.count) breeds",
          category: .network
        )

        Self.logMissingImages(responses, logService: logService)

        return await Self.markFavorites(responses)
      },
      searchBreeds: { query in
        let responses: [CatBreedResponse] = try await HttpClient.getRequest(
          endpoint: .searchBreeds(query: query)
        ).get()

        Self.logMissingImages(responses, logService: logService)

        return await Self.markFavorites(responses)
      },
      fetchBreedImages: { breedId, limit in
        let responses: [CatImageResponse] = try await HttpClient.getRequest(
          endpoint: .breedImages(breedId: breedId, limit: limit)
        ).get()

        return responses
          .filter { $0.breeds?.contains { $0.id == breedId } ?? false }
          .map(CatImage.init(from:))
      }
    )
  }()

  static let testValue = Self()

  private static func markFavorites(_ responses: [CatBreedResponse]) async -> [CatBreed] {
    @Dependency(\.breedStorageService) var breedStorageService

    let favoriteIds = Set(await breedStorageService.fetchFavorites().map(\.id))

    return responses.map { CatBreed(from: $0, isFavorite: favoriteIds.contains($0.id)) }
  }

  private static func logMissingImages(_ responses: [CatBreedResponse], logService: LogService) {
    for response in responses where response.referenceImageId == nil {
      logService.info("Breed \(response.id) (\(response.name)) has no image available", category: .images)
    }
  }
}

// MARK: Preview
#if DEBUG
extension BreedAPIService {
  static let previewValue = Self(
    fetchBreeds: { page, limit in .mocks(page: page, limit: limit) },
    searchBreeds: { query in .mocks(matching: query) },
    fetchBreedImages: { _, limit in
      (0..<limit).map { CatImage(id: "\($0)", url: "") }
    }
  )
}
#endif
