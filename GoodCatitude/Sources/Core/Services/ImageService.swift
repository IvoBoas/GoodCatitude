//
//  ImageService.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import SwiftUI
import UIKit

@DependencyClient
struct ImageService: Sendable {
  var loadImage: @Sendable (_ imageId: String) async throws -> ImageSource
}

extension ImageService {
  func imageSource(for breed: CatBreed) async -> ImageSource? {
    guard let imageId = breed.referenceImageId else {
      return .assets(.defaultBreedAvatar)
    }

    return try? await loadImage(imageId: imageId)
  }
}

extension DependencyValues {
  var imageService: ImageService {
    get { self[ImageService.self] }
    set { self[ImageService.self] = newValue }
  }
}

// MARK: Live
extension ImageService: DependencyKey {
  static let liveValue = Self(
    loadImage: { imageId in
      if let data = ImageStorageManager.loadImage(withName: imageId) {
        return .local(imageId, data)
      }

      let image: CatImageResponse = try await HttpClient.getRequest(endpoint: .image(id: imageId)).get()
      let data = Self.compress(try await HttpClient.getDataRequest(from: image.url).get())

      ImageStorageManager.saveImage(data, withName: imageId)

      return .local(imageId, data)
    }
  )

  static let testValue = Self()

  private static func compress(_ data: Data) -> Data {
    UIImage(data: data)?.jpegData(compressionQuality: .compressionQuality) ?? data
  }
}

// MARK: Preview
#if DEBUG
extension ImageService {
  static let previewValue = Self(
    loadImage: { _ in .assets(.breed) }
  )
}
#endif

// MARK: - Constants

private extension CGFloat {
  static let compressionQuality: Self = 0.5
}
