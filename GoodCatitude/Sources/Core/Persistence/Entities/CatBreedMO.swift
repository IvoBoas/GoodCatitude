//
//  CatBreedMO.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 14/12/2024.
//

import Foundation
import CoreData

class CatBreedMO: NSManagedObject {
  @NSManaged var id: String
  @NSManaged var name: String
  @NSManaged var countryCode: String?
  @NSManaged var origin: String?
  @NSManaged var breedDescription: String?
  @NSManaged var lifespan: String
  @NSManaged var temperament: String
  @NSManaged var isFavorite: Bool
  @NSManaged var imageId: String?
  @NSManaged var weightMetric: String?
  @NSManaged var energyLevel: NSNumber?
  @NSManaged var affectionLevel: NSNumber?
  @NSManaged var intelligence: NSNumber?
  @NSManaged var childFriendly: NSNumber?
  @NSManaged var grooming: NSNumber?
  @NSManaged var wikipediaURL: String?

  convenience init?(
    breed: CatBreed,
    isFavorite: Bool,
    moc: NSManagedObjectContext
  ) {
    guard let entity = NSEntityDescription.entity(forEntityName: "CatBreed", in: moc) else {
      return nil
    }

    self.init(entity: entity, insertInto: moc)

    self.id = breed.id
    self.isFavorite = isFavorite
    update(from: breed)
  }

  func update(from breed: CatBreed) {
    name = breed.name
    countryCode = breed.countryCode
    origin = breed.origin
    breedDescription = breed.description
    lifespan = breed.lifespan
    temperament = breed.temperament
    imageId = breed.referenceImageId
    weightMetric = breed.weightMetric
    energyLevel = breed.energyLevel.map(NSNumber.init(value:))
    affectionLevel = breed.affectionLevel.map(NSNumber.init(value:))
    intelligence = breed.intelligence.map(NSNumber.init(value:))
    childFriendly = breed.childFriendly.map(NSNumber.init(value:))
    grooming = breed.grooming.map(NSNumber.init(value:))
    wikipediaURL = breed.wikipediaURL
  }
}
