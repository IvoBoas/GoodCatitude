//
//  ApiEndpoint.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 14/12/2024.
//

import Foundation
import Alamofire

enum ApiEndpoint {
  private static let baseURL = "https://api.thecatapi.com/v1"

  case breeds(page: Int, limit: Int)
  case searchBreeds(query: String)
  case image(id: String)
  case breedImages(breedId: String, limit: Int)

  var url: String {
    switch self {
    case .breeds:
      return "\(ApiEndpoint.baseURL)/breeds"

    case .searchBreeds:
      return "\(ApiEndpoint.baseURL)/breeds/search"

    case .image(let id):
      return "\(ApiEndpoint.baseURL)/images/\(id)"

    case .breedImages:
      return "\(ApiEndpoint.baseURL)/images/search"
    }
  }

  var params: Parameters? {
    switch self {
    case .breeds(let page, let limit):
      return [
        "page": page,
        "limit": limit
      ]

    case .searchBreeds(let query):
      return [
        "q": query,
        "attach_image": 1
      ]

    case let .breedImages(breedId, limit):
      return [
        "breed_ids": breedId,
        "limit": limit
      ]

    case .image:
      return nil
    }
  }
}
