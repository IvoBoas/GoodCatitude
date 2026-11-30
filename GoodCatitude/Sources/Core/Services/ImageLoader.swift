//
//  ImageLoader.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import UIKit

@DependencyClient
struct ImageLoader: Sendable {
  var cachedImage: @Sendable (_ imageId: String, _ maxPixelSize: CGFloat) -> UIImage? = { _, _ in nil }
  var loadImage: @Sendable (_ imageId: String, _ maxPixelSize: CGFloat) async throws -> UIImage
}

extension ImageLoader {
  init(pipeline: ImagePipeline) {
    self.init(
      cachedImage: { pipeline.cachedImage(imageId: $0, maxPixelSize: $1) },
      loadImage: { try await pipeline.image(imageId: $0, maxPixelSize: $1) }
    )
  }
}

extension DependencyValues {
  var imageLoader: ImageLoader {
    get { self[ImageLoader.self] }
    set { self[ImageLoader.self] = newValue }
  }
}

// MARK: Live
extension ImageLoader: DependencyKey {
  static let liveValue = Self(pipeline: .live)
  static let testValue = Self()
}

// MARK: Preview
#if DEBUG
extension ImageLoader {
  static let previewValue = Self(
    cachedImage: { _, _ in UIImage(resource: .breed) },
    loadImage: { _, _ in UIImage(resource: .breed) }
  )
}
#endif
