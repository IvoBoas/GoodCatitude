//
//  FavoritesClient.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import Foundation

@DependencyClient
struct FavoritesClient: Sendable {
  var favorites: @Sendable () async -> AsyncStream<[CatBreed]> = { .finished }
  var setFavorite: @Sendable (_ breed: CatBreed, _ isFavorite: Bool) async throws -> Void
}

extension FavoritesClient {
  init(repository: FavoritesRepository) {
    self.init(
      favorites: { await repository.subscribe() },
      setFavorite: { try await repository.setFavorite($0, isFavorite: $1) }
    )
  }
}

extension DependencyValues {
  var favoritesClient: FavoritesClient {
    get { self[FavoritesClient.self] }
    set { self[FavoritesClient.self] = newValue }
  }
}

// MARK: Live
extension FavoritesClient: DependencyKey {
  static let liveValue: Self = {
    @Dependency(\.breedStorageService) var breedStorageService

    return Self(repository: FavoritesRepository(storage: breedStorageService))
  }()

  static let testValue = Self()
}

// MARK: Preview
#if DEBUG
extension FavoritesClient {
  static let previewValue = Self(repository: FavoritesRepository(storage: .previewValue))
}
#endif

// MARK: - Repository
actor FavoritesRepository {
  private let storage: BreedStorageService
  private var favorites: [CatBreed]?
  private var loadTask: Task<[CatBreed], Never>?
  private var pendingWrite: Task<Void, Error>?
  private var continuations: [UUID: AsyncStream<[CatBreed]>.Continuation] = [:]

  init(storage: BreedStorageService) {
    self.storage = storage
  }

  func subscribe() -> AsyncStream<[CatBreed]> {
    let (stream, continuation) = AsyncStream.makeStream(of: [CatBreed].self, bufferingPolicy: .bufferingNewest(1))
    let id = UUID()

    continuations[id] = continuation
    continuation.onTermination = { _ in
      Task { await self.unsubscribe(id) }
    }

    if let favorites {
      continuation.yield(favorites)
    } else {
      Task { await loadIfNeeded() }
    }

    return stream
  }

  func setFavorite(_ breed: CatBreed, isFavorite: Bool) async throws {
    await loadIfNeeded()
    update(breed, isFavorite: isFavorite)

    let previousWrite = pendingWrite
    let write = Task { [storage] in
      _ = await previousWrite?.result
      try await storage.setFavorite(breed: breed, isFavorite: isFavorite)
    }
    pendingWrite = write

    do {
      try await write.value
    } catch {
      if contains(breed.id) == isFavorite {
        update(breed, isFavorite: !isFavorite)
      }

      throw error
    }
  }
}

private extension FavoritesRepository {
  func loadIfNeeded() async {
    guard favorites == nil else { return }

    let task = loadTask ?? Task { [storage] in await storage.fetchFavorites() }
    loadTask = task

    let loaded = await task.value

    guard favorites == nil else { return }

    favorites = loaded.sortedByName()
    broadcast()
  }

  func update(_ breed: CatBreed, isFavorite: Bool) {
    var updated = (favorites ?? []).filter { $0.id != breed.id }

    if isFavorite {
      var breed = breed
      breed.isFavorite = true
      updated.append(breed)
    }

    favorites = updated.sortedByName()
    broadcast()
  }

  func contains(_ id: String) -> Bool {
    favorites?.contains { $0.id == id } ?? false
  }

  func broadcast() {
    guard let favorites else { return }

    for continuation in continuations.values {
      continuation.yield(favorites)
    }
  }

  func unsubscribe(_ id: UUID) {
    continuations[id] = nil
  }
}

private extension Array where Element == CatBreed {
  func sortedByName() -> Self {
    sorted { $0.name < $1.name }
  }
}
