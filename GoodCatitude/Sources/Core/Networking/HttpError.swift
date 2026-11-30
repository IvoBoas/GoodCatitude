//
//  HttpError.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import Foundation

enum HttpError: Error, Equatable {
  case networkUnavailable
  case invalidResponse
  case unknown

  static func from(_ error: Error) -> HttpError {
    if let httpError = error as? HttpError {
      return httpError
    }

    if let urlError = error as? URLError {
      switch urlError.code {
      case .notConnectedToInternet, .networkConnectionLost, .timedOut:
        return .networkUnavailable
      default:
        return .unknown
      }
    }

    return .unknown
  }
}
