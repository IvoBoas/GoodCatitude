//
//  ImageDownsampler.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ImageIO
import UIKit

enum ImageDownsampler {
  static func image(from data: Data, maxPixelSize: CGFloat) -> UIImage? {
    thumbnail(from: data, maxPixelSize: maxPixelSize).map(UIImage.init(cgImage:))
  }

  static func jpegData(from data: Data, maxPixelSize: CGFloat, compressionQuality: CGFloat) -> Data? {
    image(from: data, maxPixelSize: maxPixelSize)?.jpegData(compressionQuality: compressionQuality)
  }

  private static func thumbnail(from data: Data, maxPixelSize: CGFloat) -> CGImage? {
    let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary

    guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else {
      return nil
    }

    let thumbnailOptions = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceShouldCacheImmediately: true,
      kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
    ] as CFDictionary

    return CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions)
  }
}
