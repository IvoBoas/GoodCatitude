//
//  ImagePipelineTests.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import UIKit
import XCTest
@testable import GoodCatitude

final class ImagePipelineTests: XCTestCase {
  func testImage_LoadsFromStorageWithoutDownloading() async throws {
    let downloads = LockIsolated(0)
    let pipeline = makeSUT(stored: ["1": .imageData()]) { _ in
      downloads.withValue { $0 += 1 }
      return .imageData()
    }

    let image = try await pipeline.image(imageId: "1", maxPixelSize: 100)

    XCTAssertEqual(max(image.size.width, image.size.height), 100)
    XCTAssertEqual(downloads.value, 0)
  }

  func testImage_DownloadsAndSavesWhenNotStored() async throws {
    let saved = LockIsolated<[String: Data]>([:])
    let data = Data.imageData()
    let pipeline = makeSUT(saved: saved) { _ in data }

    _ = try await pipeline.image(imageId: "1", maxPixelSize: 100)

    XCTAssertEqual(saved.value, ["1": data])
  }

  func testImage_CachesDecodedImageInMemory() async throws {
    let downloads = LockIsolated(0)
    let pipeline = makeSUT { _ in
      downloads.withValue { $0 += 1 }
      return .imageData()
    }

    XCTAssertNil(pipeline.cachedImage(imageId: "1", maxPixelSize: 100))

    let image = try await pipeline.image(imageId: "1", maxPixelSize: 100)
    let cachedImage = try await pipeline.image(imageId: "1", maxPixelSize: 100)

    XCTAssertIdentical(image, cachedImage)
    XCTAssertIdentical(pipeline.cachedImage(imageId: "1", maxPixelSize: 100), image)
    XCTAssertEqual(downloads.value, 1)
  }

  func testImage_ConcurrentRequestsShareOneDownload() async throws {
    let downloads = LockIsolated(0)
    let pipeline = makeSUT { _ in
      downloads.withValue { $0 += 1 }
      try await Task.sleep(for: .milliseconds(50))
      return .imageData()
    }

    async let small = pipeline.image(imageId: "1", maxPixelSize: 50)
    async let large = pipeline.image(imageId: "1", maxPixelSize: 100)
    _ = try await (small, large)

    XCTAssertEqual(downloads.value, 1)
  }

  func testImage_DownloadFailure_Throws() async {
    let pipeline = makeSUT { _ in throw HttpError.networkUnavailable }

    do {
      _ = try await pipeline.image(imageId: "1", maxPixelSize: 100)
      XCTFail("Expected an error")
    } catch {
      XCTAssertNil(pipeline.cachedImage(imageId: "1", maxPixelSize: 100))
    }
  }

  func testImage_InvalidData_ThrowsDecodingFailed() async {
    let pipeline = makeSUT { _ in Data([0x01, 0x02, 0x03]) }

    do {
      _ = try await pipeline.image(imageId: "1", maxPixelSize: 100)
      XCTFail("Expected an error")
    } catch {
      XCTAssertEqual(error as? ImagePipeline.PipelineError, .decodingFailed)
    }
  }
}

extension ImagePipelineTests {
  private func makeSUT(
    stored: [String: Data] = [:],
    saved: LockIsolated<[String: Data]> = LockIsolated([:]),
    download: @escaping @Sendable (String) async throws -> Data
  ) -> ImagePipeline {
    ImagePipeline(
      storage: ImagePipeline.Storage(
        load: { stored[$0] },
        save: { data, imageId in saved.withValue { $0[imageId] = data } }
      ),
      download: download
    )
  }
}

private extension Data {
  static func imageData(size: CGSize = CGSize(width: 400, height: 300)) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1

    return UIGraphicsImageRenderer(size: size, format: format)
      .image { context in
        UIColor.orange.setFill()
        context.fill(CGRect(origin: .zero, size: size))
      }
      .pngData() ?? Data()
  }
}
