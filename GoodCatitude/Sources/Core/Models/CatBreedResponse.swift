//
//  CatBreedResponse.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import Foundation

struct CatBreedResponse: Decodable, Equatable {
  struct Weight: Decodable, Equatable {
    let metric: String?
  }

  let id: String
  let name: String
  let countryCode: String?
  let origin: String?
  let description: String?
  let lifespan: String
  let temperament: String
  let referenceImageId: String?
  let weight: Weight?
  let energyLevel: Int?
  let affectionLevel: Int?
  let intelligence: Int?
  let childFriendly: Int?
  let grooming: Int?
  let wikipediaURL: String?

  enum CodingKeys: String, CodingKey {
    case id
    case name
    case countryCode = "country_code"
    case origin
    case description
    case temperament
    case referenceImageId = "reference_image_id"
    case lifespan = "life_span"
    case weight
    case energyLevel = "energy_level"
    case affectionLevel = "affection_level"
    case intelligence
    case childFriendly = "child_friendly"
    case grooming
    case wikipediaURL = "wikipedia_url"
  }
}
