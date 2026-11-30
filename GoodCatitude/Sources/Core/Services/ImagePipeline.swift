//
//  ImagePipeline.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import UIKit

actor ImagePipeline {
  struct Storage: Sendable {
    var load: @Sendable (_ imageId: String) -> Data?
    var save: @Sendable (_ data: Data, _ imageId: String) -> Void
  }

  enum PipelineError: Error, Equatable {
    case decodingFailed
  }

  @Dependency(\.logService) private var logService

  private let memoryCache = ImageMemoryCache()
  private let storage: Storage
  private let download: @Sendable (_ imageId: String) async throws -> Data
  private var dataTasks: [String: Task<Data, Error>] = [:]

  init(
    storage: Storage,
    download: @escaping @Sendable (_ imageId: String) async throws -> Data
  ) {
    self.storage = storage
    self.download = download
  }

  nonisolated func cachedImage(imageId: String, maxPixelSize: CGFloat) -> UIImage? {
    memoryCache.image(forKey: Self.cacheKey(imageId: imageId, maxPixelSize: maxPixelSize))
  }

  func image(imageId: String, maxPixelSize: CGFloat) async throws -> UIImage {
    let key = Self.cacheKey(imageId: imageId, maxPixelSize: maxPixelSize)

    if let image = memoryCache.image(forKey: key) {
      return image
    }

    let data = try await data(imageId: imageId)

    let image = try await Task.detached(priority: .userInitiated) { [logService] in
      guard let image = ImageDownsampler.image(from: data, maxPixelSize: maxPixelSize) else {
        logService.error("Failed to decode image \(imageId)", category: .images)
        throw PipelineError.decodingFailed
      }

      return image
    }.value

    memoryCache.insert(image, forKey: key)

    return image
  }

  private func data(imageId: String) async throws -> Data {
    if let task = dataTasks[imageId] {
      return try await task.value
    }

    let task = Task.detached(priority: .userInitiated) { [storage, download, logService] in
      if let data = storage.load(imageId) {
        return data
      }

      logService.info("Image \(imageId) not cached, downloading", category: .images)

      let data = try await download(imageId)
      storage.save(data, imageId)

      return data
    }

    dataTasks[imageId] = task
    defer { dataTasks[imageId] = nil }

    return try await task.value
  }

  private static func cacheKey(imageId: String, maxPixelSize: CGFloat) -> String {
    "\(imageId)@\(Int(maxPixelSize.rounded()))"
  }
}

// MARK: - Live
extension ImagePipeline {
  static let live = ImagePipeline(
    storage: Storage(
      load: { ImageStorageManager.loadImage(withName: $0) },
      save: { ImageStorageManager.saveImage($0, withName: $1) }
    ),
    download: { imageId in
      @Dependency(\.httpClient) var httpClient

      let image: CatImageResponse = try await httpClient.get(.image(id: imageId))
      let data = try await httpClient.getData(from: image.url)

      return ImageDownsampler.jpegData(
        from: data,
        maxPixelSize: .storedImageMaxPixelSize,
        compressionQuality: .storedImageCompressionQuality
      ) ?? data
    }
  )
}

// MARK: - Memory cache
private final class ImageMemoryCache: @unchecked Sendable {
  private let cache: NSCache<NSString, UIImage> = {
    let cache = NSCache<NSString, UIImage>()
    cache.totalCostLimit = .memoryCacheCostLimit
    return cache
  }()

  func image(forKey key: String) -> UIImage? {
    cache.object(forKey: key as NSString)
  }

  func insert(_ image: UIImage, forKey key: String) {
    let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
    cache.setObject(image, forKey: key as NSString, cost: cost)
  }
}

// MARK: - Constants
private extension CGFloat {
  static let storedImageMaxPixelSize: Self = 1200
  static let storedImageCompressionQuality: Self = 0.5
}

private extension Int {
  static let memoryCacheCostLimit: Self = 64 * 1024 * 1024
}
