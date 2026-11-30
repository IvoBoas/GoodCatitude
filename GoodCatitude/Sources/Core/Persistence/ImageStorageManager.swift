//
//  ImageStorageManager.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import Foundation
import ComposableArchitecture

struct ImageStorageManager {
  private static let directory: URL = {
    let directory = URL.applicationSupportDirectory.appending(path: "Breeds", directoryHint: .isDirectory)
    migrateLegacyDirectory(to: directory)
    return directory
  }()

  static func saveImage(
    _ data: Data,
    withName fileName: String
  ) {
    ensureDirectoryExists()

    let fileURL = fileURL(for: fileName)

    try? data.write(to: fileURL, options: [.atomic, .completeFileProtection])
  }

  static func loadImage(
    withName fileName: String
  ) -> Data? {
    let fileURL = fileURL(for: fileName)

    return try? Data(contentsOf: fileURL)
  }

  static func imageExists(
    withName fileName: String
  ) -> Bool {
    let fileURL = fileURL(for: fileName)

    return FileManager.default.fileExists(atPath: fileURL.path)
  }

  static func removeImage(
    withName fileName: String
  ) {
    let fileURL = fileURL(for: fileName)

    try? FileManager.default.removeItem(at: fileURL)
  }
}

extension ImageStorageManager {
  private static func fileURL(for fileName: String) -> URL {
    return directory.appendingPathComponent(fileName)
  }

  private static func ensureDirectoryExists() {
    guard !FileManager.default.fileExists(atPath: directory.path) else { return }

    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    excludeFromBackup(directory)
  }

  private static func migrateLegacyDirectory(to directory: URL) {
    let fileManager = FileManager.default
    let legacyDirectory = URL.documentsDirectory.appending(path: "Breeds", directoryHint: .isDirectory)

    guard fileManager.fileExists(atPath: legacyDirectory.path),
          !fileManager.fileExists(atPath: directory.path) else {
      return
    }

    try? fileManager.createDirectory(at: directory.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? fileManager.moveItem(at: legacyDirectory, to: directory)
    excludeFromBackup(directory)
  }

  private static func excludeFromBackup(_ url: URL) {
    var url = url
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? url.setResourceValues(values)
  }
}
