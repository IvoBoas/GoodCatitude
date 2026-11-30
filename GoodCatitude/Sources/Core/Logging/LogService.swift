//
//  LogService.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import Foundation
import OSLog

struct LogService: Sendable {
  enum Level: Sendable {
    case debug
    case info
    case error
  }

  enum Category: String, Sendable {
    case network
    case database
    case images
  }

  var log: @Sendable (_ level: Level, _ category: Category, _ message: String) -> Void
}

extension LogService {
  func debug(_ message: String, category: Category) {
    log(.debug, category, message)
  }

  func info(_ message: String, category: Category) {
    log(.info, category, message)
  }

  func error(_ message: String, error: (any Error)? = nil, category: Category) {
    log(.error, category, error.map { "\(message): \($0)" } ?? message)
  }
}

extension DependencyValues {
  var logService: LogService {
    get { self[LogService.self] }
    set { self[LogService.self] = newValue }
  }
}

// MARK: Live
extension LogService: DependencyKey {
	static let liveValue: Self = .init { level, category, message in
    let line = "\(level.icon)\(category.icon) \(message)"

    Logger(subsystem: .subsystem, category: category.rawValue)
      .log(level: level.osLogType, "\(line, privacy: .public)")
  }

	static let testValue: Self = .init { _, _, _ in }
}

private extension LogService.Level {
  var osLogType: OSLogType {
    switch self {
    case .debug: .debug
    case .info: .info
    case .error: .error
    }
  }

  var icon: String {
    switch self {
    case .debug: "🐞"
    case .info: "ℹ️"
    case .error: "❌"
    }
  }
}

private extension LogService.Category {
  var icon: String {
    switch self {
    case .network: "🌐"
    case .database: "💾"
    case .images: "🖼️"
    }
  }
}

private extension String {
  static let subsystem = Bundle.main.bundleIdentifier ?? "GoodCatitude"
}
