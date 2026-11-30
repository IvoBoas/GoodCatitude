//
//  Secrets.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import Foundation

enum Secrets {
  static let apiKey: String? = {
    guard let value = Bundle.main.object(forInfoDictionaryKey: "API_KEY") as? String, !value.isEmpty else {
      return nil
    }

    return value
  }()
}
