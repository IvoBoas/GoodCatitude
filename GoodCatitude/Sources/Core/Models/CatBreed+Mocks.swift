//
//  CatBreed+Mocks.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

#if DEBUG
import SwiftUI

extension Array where Element == CatBreed {
  static func mocks(page: Int, limit: Int) -> Self {
    let names = ["Abyssinian", "Bengal", "Siamese"]

    return (0..<limit).map { index in
      CatBreed(
        id: "\(page * limit + index)",
        name: names[index % names.count],
        countryCode: nil,
        origin: nil,
        description: nil,
        lifespan: "lifespan",
        temperament: "temperament",
        isFavourite: Bool.random(),
        referenceImageId: "0XYvRd7oD",
        image: .loading
      )
    }
  }

  static func mocks(matching query: String) -> Self {
    mocks(page: 0, limit: 10).filter { $0.name.lowercased().contains(query.lowercased()) }
  }

  static var favouriteMocks: Self {
    (1...3).map { index in
      CatBreed(
        id: "\(index)",
        name: "Siamese",
        countryCode: "TH",
        origin: "Thailand",
        description: "Elegant and graceful, the Siamese cat is one of the oldest and most recognizable Asian breeds.",
        lifespan: "15",
        temperament: "Affectionate, Social, Intelligent, Playful, Active",
        isFavourite: true,
        referenceImageId: "1",
        image: .assets(.breed)
      )
    }
  }
}
#endif
