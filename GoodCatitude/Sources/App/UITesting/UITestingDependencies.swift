//
//  UITestingDependencies.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

#if DEBUG
import ComposableArchitecture
import UIKit

extension BreedAPIService {
	static let uiTesting = Self(
		fetchBreeds: { page, limit in
			let breeds = CatBreed.uiTestingFixtures.dropFirst(page * limit).prefix(limit)
			return await markingFavorites(Array(breeds))
		},
		searchBreeds: { query in
			let breeds = CatBreed.uiTestingFixtures.filter { $0.name.localizedCaseInsensitiveContains(query) }
			return await markingFavorites(breeds)
		},
		fetchBreedImages: { breedId, limit in
			(1...max(limit, 1)).map { CatImage(id: "\(breedId)-\($0)", url: "") }
		}
	)

	static let uiTestingFailing = Self(
		fetchBreeds: { _, _ in throw HttpError.networkUnavailable },
		searchBreeds: { _ in throw HttpError.networkUnavailable },
		fetchBreedImages: { _, _ in throw HttpError.networkUnavailable }
	)

	private static func markingFavorites(_ breeds: [CatBreed]) async -> [CatBreed] {
		@Dependency(\.breedStorageService) var breedStorageService

		let favoriteIds = Set(await breedStorageService.fetchFavorites().map(\.id))

		return breeds.map { breed in
			var breed = breed
			breed.isFavorite = favoriteIds.contains(breed.id)
			return breed
		}
	}
}

extension ImageLoader {
	static let uiTesting = Self(
		cachedImage: { _, _ in UIImage(resource: .defaultBreedAvatar) },
		loadImage: { _, _ in UIImage(resource: .defaultBreedAvatar) }
	)
}

extension CatBreed {
	static let uiTestingFixtures: [CatBreed] = [
		fixture(id: "abys", name: "Abyssinian", countryCode: "EG", origin: "Egypt"),
		fixture(id: "beng", name: "Bengal", countryCode: "US", origin: "United States"),
		fixture(id: "birm", name: "Birman", countryCode: "FR", origin: "France"),
		fixture(id: "bsho", name: "British Shorthair", countryCode: "GB", origin: "United Kingdom"),
		fixture(id: "bure", name: "Burmese", countryCode: "MM", origin: "Burma"),
		fixture(id: "char", name: "Chartreux", countryCode: "FR", origin: "France"),
		fixture(id: "drex", name: "Devon Rex", countryCode: "GB", origin: "United Kingdom"),
		fixture(id: "emau", name: "Egyptian Mau", countryCode: "EG", origin: "Egypt"),
		fixture(id: "mcoo", name: "Maine Coon", countryCode: "US", origin: "United States"),
		fixture(id: "norw", name: "Norwegian Forest Cat", countryCode: "NO", origin: "Norway"),
		fixture(id: "pers", name: "Persian", countryCode: "IR", origin: "Iran"),
		fixture(id: "ragd", name: "Ragdoll", countryCode: "US", origin: "United States"),
		fixture(id: "rblu", name: "Russian Blue", countryCode: "RU", origin: "Russia"),
		fixture(id: "siam", name: "Siamese", countryCode: "TH", origin: "Thailand"),
		fixture(id: "sphy", name: "Sphynx", countryCode: "CA", origin: "Canada")
	]

	private static func fixture(id: String, name: String, countryCode: String, origin: String) -> CatBreed {
		CatBreed(
			id: id,
			name: name,
			countryCode: countryCode,
			origin: origin,
			description: "The \(name) is a friendly and curious breed that loves to spend time with its people.",
			lifespan: "12 - 15",
			temperament: "Active, Curious, Affectionate, Playful",
			isFavorite: false,
			referenceImageId: "\(id)-reference",
			weightMetric: "3 - 6",
			energyLevel: 4,
			affectionLevel: 5,
			intelligence: 4,
			childFriendly: 3,
			grooming: 2,
			wikipediaURL: "https://en.wikipedia.org/wiki/Cat"
		)
	}
}
#endif
