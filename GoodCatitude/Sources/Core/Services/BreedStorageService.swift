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
  var fetchFavourites: @Sendable () async -> [CatBreed] = { [] }
  var saveBreeds: @Sendable (_ breeds: [CatBreed]) async throws -> Void
  var setFavourite: @Sendable (_ id: String, _ isFavourite: Bool) async throws -> Void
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
      await Self.read { crud, context in
        crud.getCatBreedPage(page, limit: limit, moc: context)
      }
    },
    searchBreeds: { query in
      await Self.read { crud, context in
        crud.searchCatBreed(query: query, moc: context)
      }
    },
    fetchFavourites: {
      await Self.read { crud, context in
        crud.getFavouriteBreeds(moc: context)
      }
    },
    saveBreeds: { breeds in
      try await Self.write { crud, context in
        for breed in breeds {
          _ = crud.createOrUpdateCatBreed(
            id: breed.id,
            name: breed.name,
            countryCode: breed.countryCode,
            origin: breed.origin,
            breedDescription: breed.description,
            lifespan: breed.lifespan,
            temperament: breed.temperament,
            imageId: breed.referenceImageId,
            moc: context
          )
        }
      }
    },
    setFavourite: { id, isFavourite in
      try await Self.write { crud, context in
        crud.getCatBreed(id, moc: context)?.isFavourite = isFavourite
      }
    }
  )

  static let testValue = Self()

  private static func read(
    _ fetch: @escaping (CatBreedCrud, NSManagedObjectContext) -> [CatBreedMO]
  ) async -> [CatBreed] {
    @Dependency(\.catBreedCrud) var crud
    @Dependency(\.persistentContainer) var container

    let context = container.viewContext

    return await context.perform {
      fetch(crud, context).map(CatBreed.init(entity:))
    }
  }

  private static func write(
    _ update: @escaping (CatBreedCrud, NSManagedObjectContext) -> Void
  ) async throws {
    @Dependency(\.catBreedCrud) var crud
    @Dependency(\.persistentContainer) var container

    let context = container.newBackgroundContext()

    try await context.perform {
      update(crud, context)

      try context.saveIfNeeded()
    }
  }
}

// MARK: Preview
#if DEBUG
extension BreedStorageService {
  static let previewValue = Self(
    fetchBreeds: { page, limit in .mocks(page: page, limit: limit) },
    searchBreeds: { query in .mocks(matching: query) },
    fetchFavourites: { .favouriteMocks },
    saveBreeds: { _ in },
    setFavourite: { _, _ in }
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
      isFavourite: entity.isFavourite,
      referenceImageId: entity.imageId,
      image: .loading
    )
  }
}
