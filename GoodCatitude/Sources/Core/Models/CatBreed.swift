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
  var image: ImageSource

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
    image: ImageSource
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
    self.image = image
  }

  init(
    from response: CatBreedResponse,
    isFavorite: Bool
  ) {
    self.id = response.id
    self.name = response.name
    self.countryCode = response.countryCode
    self.origin = response.origin
    self.description = response.description
    self.temperament = response.temperament
    self.referenceImageId = response.referenceImageId
    self.isFavorite = isFavorite
    self.image = .loading
    self.lifespan = response.lifespan
      .replacingOccurrences(of: " ", with: "")
      .split(separator: "-")
      .last?
      .toString() ?? response.lifespan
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

extension String.SubSequence {
  func toString() -> String {
    return String(self)
  }
}
