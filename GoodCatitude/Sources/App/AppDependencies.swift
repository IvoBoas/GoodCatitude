//
//  AppDependencies.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 14/12/2024.
//

import Foundation
import ComposableArchitecture
import CoreData

extension DependencyValues {
  var persistentContainer: NSPersistentContainer {
    get { self[PersistentContainerKeys.self] }
    set { self[PersistentContainerKeys.self] = newValue }
  }

  var catBreedCrud: CatBreedCrud {
    get { self[CatBreedCrudKey.self] }
    set { self[CatBreedCrudKey.self] = newValue }
  }
}

private enum PersistentContainerKeys: DependencyKey {
  static let liveValue = PersistenceController.shared.container
  static let previewValue = PersistenceController.preview.container
  static let testValue = PersistenceController(inMemory: true).container
}

private enum CatBreedCrudKey: DependencyKey {
  static let liveValue = CatBreedCrud()
  static let previewValue = CatBreedCrud()
  static let testValue = CatBreedCrud()
}
