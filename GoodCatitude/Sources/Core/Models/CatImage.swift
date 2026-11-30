//
//  CatImage.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import Foundation

struct CatImage: Equatable, Identifiable, Sendable {
  let id: String
  let url: String
}

extension CatImage {
  init(from response: CatImageResponse) {
    self.init(id: response.id, url: response.url)
  }
}
