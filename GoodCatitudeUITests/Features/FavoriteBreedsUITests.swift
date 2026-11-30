//
//  FavoriteBreedsUITests.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

final class FavoriteBreedsUITests: UITestCase {
	func testFavorites_StartEmpty() {
		let app = launchApp()

		TabBar(app: app).openFavorites()

		XCTAssertTrue(app.staticTexts["No Favorites"].waitForExistence(timeout: .uiTimeout))
	}

	func testFavoritingFromList_AddsBreedToFavorites() {
		let app = launchApp()
		let tabBar = TabBar(app: app)
		let breeds = BreedGridScreen(app: app)

		breeds.toggleFavorite("beng")
		XCTAssertTrue(breeds.favoriteButton("beng").waitForSelection(true))

		let favorites = tabBar.openFavorites()

		XCTAssertTrue(favorites.card("beng").waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(favorites.favoriteButton("beng").isSelected)
		XCTAssertFalse(favorites.card("abys").exists)
	}

	func testUnfavoritingFromFavorites_RemovesBreedEverywhere() {
		let app = launchApp()
		let tabBar = TabBar(app: app)
		let breeds = BreedGridScreen(app: app)

		breeds.toggleFavorite("beng")
		XCTAssertTrue(breeds.favoriteButton("beng").waitForSelection(true))

		let favorites = tabBar.openFavorites()
		favorites.toggleFavorite("beng")

		XCTAssertTrue(app.staticTexts["No Favorites"].waitForExistence(timeout: .uiTimeout))

		let breedsAgain = tabBar.openBreeds()

		XCTAssertTrue(breedsAgain.favoriteButton("beng").waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(breedsAgain.favoriteButton("beng").waitForSelection(false))
	}

	func testOpeningFavorite_ShowsDetails() {
		let app = launchApp()
		let tabBar = TabBar(app: app)
		let breeds = BreedGridScreen(app: app)

		breeds.toggleFavorite("abys")
		XCTAssertTrue(breeds.favoriteButton("abys").waitForSelection(true))

		let details = tabBar.openFavorites().openBreed("abys")

		XCTAssertTrue(details.name.waitForExistence(timeout: .uiTimeout))
		XCTAssertEqual(details.name.label, "Abyssinian")
		XCTAssertTrue(details.favoriteButton.isSelected)
	}
}
