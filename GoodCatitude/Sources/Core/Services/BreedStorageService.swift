//
//  BreedStorageService.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import CoreData
import Foundation

@DependencyClient
struct BreedStorageService: Sendable {
  var fetchBreeds: @Sendable (_ page: Int, _ limit: Int) async -> [CatBreed] = { _, _ in [] }
  var searchBreeds: @Sendable (_ query: String) async -> [CatBreed] = { _ in [] }
  var fetchFavorites: @Sendable () async -> [CatBreed] = { [] }
  var saveBreeds: @Sendable (_ breeds: [CatBreed]) async throws -> Void
  var setFavorite: @Sendable (_ breed: CatBreed, _ isFavorite: Bool) async throws -> Void
}

extension DependencyValues {
  var breedStorageService: BreedStorageService {
    get { self[BreedStorageService.self] }
    set { self[BreedStorageService.self] = newValue }
  }
}

// MARK: Live
extension BreedStorageService: DependencyKey {
  static let liveValue = Self(
    fetchBreeds: { page, limit in
      @Dependency(\.logService) var logService

      let breeds = await Self.read { crud, context in
        crud.getCatBreedPage(page, limit: limit, moc: context)
      }

      logService.info(
        "Fetched breeds page \(page) (limit \(limit)) from database: \(breeds.count) breeds",
        category: .database
      )

      return breeds
    },
    searchBreeds: { query in
      await Self.read { crud, context in
        crud.searchCatBreed(query: query, moc: context)
      }
    },
    fetchFavorites: {
      await Self.read { crud, context in
        crud.getFavoriteBreeds(moc: context)
      }
    },
    saveBreeds: { breeds in
      @Dependency(\.logService) var logService

      do {
        try await Self.write { crud, context in
          for breed in breeds {
            _ = crud.createOrUpdateCatBreed(breed, moc: context)
          }
        }

        logService.info("Saved \(breeds.count) breeds to database", category: .database)
      } catch {
        logService.error("Failed to save \(breeds.count) breeds to database", error: error, category: .database)
        throw error
      }
    },
    setFavorite: { breed, isFavorite in
      @Dependency(\.logService) var logService

      do {
        try await Self.write { crud, context in
          crud.createOrUpdateCatBreed(breed, moc: context)?.isFavorite = isFavorite
        }

        logService.info("Set favorite for breed \(breed.id): isFavorite = \(isFavorite)", category: .database)
      } catch {
        logService.error("Failed to set favorite for breed \(breed.id)", error: error, category: .database)
        throw error
      }
    }
  )

  static let testValue = Self()

  private static let crud = CatBreedCrud()

  private static func read(
    _ fetch: @escaping (CatBreedCrud, NSManagedObjectContext) -> [CatBreedMO]
  ) async -> [CatBreed] {
    let context = PersistenceController.shared.container.newBackgroundContext()

    return await context.perform {
      fetch(crud, context).map(CatBreed.init(entity:))
    }
  }

  private static func write(
    _ update: @escaping (CatBreedCrud, NSManagedObjectContext) -> Void
  ) async throws {
    let context = PersistenceController.shared.container.newBackgroundContext()

    try await context.perform {
      update(crud, context)

      do {
        try context.saveIfNeeded()
      } catch {
        context.rollback()
        throw error
      }
    }
  }
}

// MARK: Preview
#if DEBUG
extension BreedStorageService {
  static let previewValue = Self(
    fetchBreeds: { page, limit in .mocks(page: page, limit: limit) },
    searchBreeds: { query in .mocks(matching: query) },
    fetchFavorites: { .favoriteMocks },
    saveBreeds: { _ in },
    setFavorite: { _, _ in }
  )
}
#endif

private extension CatBreed {
  init(entity: CatBreedMO) {
    self.init(
      id: entity.id,
      name: entity.name,
      countryCode: entity.countryCode,
      origin: entity.origin,
      description: entity.breedDescription,
      lifespan: entity.lifespan,
      temperament: entity.temperament,
      isFavorite: entity.isFavorite,
      referenceImageId: entity.imageId,
      weightMetric: entity.weightMetric,
      energyLevel: entity.energyLevel?.intValue,
      affectionLevel: entity.affectionLevel?.intValue,
      intelligence: entity.intelligence?.intValue,
      childFriendly: entity.childFriendly?.intValue,
      grooming: entity.grooming?.intValue,
      wikipediaURL: entity.wikipediaURL
    )
  }
}
