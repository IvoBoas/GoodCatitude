//
//  CatBreed.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import Foundation

struct CatBreed: Equatable, Identifiable {
  let id: String
  let name: String
  let countryCode: String?
  let origin: String?
  let description: String?
  let lifespan: String
  let temperament: String
  var isFavorite: Bool
  let referenceImageId: String?
  let weightMetric: String?
  let energyLevel: Int?
  let affectionLevel: Int?
  let intelligence: Int?
  let childFriendly: Int?
  let grooming: Int?
  let wikipediaURL: String?

  init(
    id: String,
    name: String,
    countryCode: String?,
    origin: String?,
    description: String?,
    lifespan: String,
    temperament: String,
    isFavorite: Bool,
    referenceImageId: String?,
    weightMetric: String? = nil,
    energyLevel: Int? = nil,
    affectionLevel: Int? = nil,
    intelligence: Int? = nil,
    childFriendly: Int? = nil,
    grooming: Int? = nil,
    wikipediaURL: String? = nil
  ) {
    self.id = id
    self.name = name
    self.countryCode = countryCode
    self.origin = origin
    self.description = description
    self.lifespan = lifespan
    self.temperament = temperament
    self.isFavorite = isFavorite
    self.referenceImageId = referenceImageId
    self.weightMetric = weightMetric
    self.energyLevel = energyLevel
    self.affectionLevel = affectionLevel
    self.intelligence = intelligence
    self.childFriendly = childFriendly
    self.grooming = grooming
    self.wikipediaURL = wikipediaURL
  }

  init(
    from response: CatBreedResponse,
    isFavorite: Bool
  ) {
    self.init(
      id: response.id,
      name: response.name,
      countryCode: response.countryCode,
      origin: response.origin,
      description: response.description,
      lifespan: response.lifespan,
      temperament: response.temperament,
      isFavorite: isFavorite,
      referenceImageId: response.referenceImageId,
      weightMetric: response.weight?.metric,
      energyLevel: response.energyLevel,
      affectionLevel: response.affectionLevel,
      intelligence: response.intelligence,
      childFriendly: response.childFriendly,
      grooming: response.grooming,
      wikipediaURL: response.wikipediaURL
    )
  }
}

extension CatBreed {
  var flagEmoji: String? {
    guard let countryCode else { return nil }

    let emoji = countryCode.uppercased().unicodeScalars
      .compactMap { UnicodeScalar($0.value + .flagScalarBase) }
      .map(String.init)
      .joined()

    return emoji.isEmpty ? nil : emoji
  }
}

private extension UInt32 {
  static let flagScalarBase: Self = 127397
}
