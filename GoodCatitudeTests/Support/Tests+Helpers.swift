//
//  Tests+Helpers.swift
//  GoodCatitudeTests
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import Foundation
@testable import GoodCatitude

extension CatBreedResponse {
  init(
    id: String,
    name: String
  ) {
    self.init(
      id: id,
      name: name,
      countryCode: nil,
      origin: nil,
      description: nil,
      lifespan: "",
      temperament: "",
      referenceImageId: id,
      weight: nil,
      energyLevel: nil,
      affectionLevel: nil,
      intelligence: nil,
      childFriendly: nil,
      grooming: nil,
      wikipediaURL: nil
    )
  }
}

extension CatBreed {
  init(
    id: String,
    name: String,
    isFavorite: Bool = false
  ) {
    self.init(
      id: id,
      name: name,
      countryCode: nil,
      origin: nil,
      description: nil,
      lifespan: "",
      temperament: "",
      isFavorite: isFavorite,
      referenceImageId: id
    )
  }
}
