//
//  CatBreedCrud.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 14/12/2024.
//

import Foundation
import CoreData

final class CatBreedCrud {
	func getCatBreed(
		_ id: String,
		moc: NSManagedObjectContext
	) -> CatBreedMO? {
		let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "CatBreed")

		fetchRequest.predicate = NSPredicate(format: "id == %@", id)
		fetchRequest.fetchLimit = 1

		return try? moc.fetch(fetchRequest).first as? CatBreedMO
	}

	func getFavoriteBreeds(
		moc: NSManagedObjectContext
	) -> [CatBreedMO] {
		let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "CatBreed")

		fetchRequest.predicate = NSPredicate(format: "isFavorite == YES")

		return (try? moc.fetch(fetchRequest) as? [CatBreedMO]) ?? []
	}

	func getCatBreedPage(
		_ page: Int,
		limit: Int,
		moc: NSManagedObjectContext
	) -> [CatBreedMO] {
		let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "CatBreed")

		fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \CatBreedMO.name, ascending: true)]
		fetchRequest.fetchLimit = limit
		fetchRequest.fetchOffset = page * limit

		return (try? moc.fetch(fetchRequest) as? [CatBreedMO]) ?? []
	}

	func searchCatBreed(
		query: String,
		moc: NSManagedObjectContext
	) -> [CatBreedMO] {
		let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "CatBreed")

		fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \CatBreedMO.name, ascending: true)]
		fetchRequest.predicate = NSPredicate(format: "name CONTAINS[c] %@", query)

		return (try? moc.fetch(fetchRequest) as? [CatBreedMO]) ?? []
	}

	func createOrUpdateCatBreed(
		_ breed: CatBreed,
		moc: NSManagedObjectContext
	) -> CatBreedMO? {
		guard let entity = getCatBreed(breed.id, moc: moc) else {
			return CatBreedMO(breed: breed, isFavorite: false, moc: moc)
		}

		entity.update(from: breed)

		return entity
	}
}
