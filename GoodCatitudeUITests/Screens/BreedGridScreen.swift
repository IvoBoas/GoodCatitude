//
//  BreedGridScreen.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

@MainActor
struct BreedGridScreen {
	let app: XCUIApplication

	var scrollView: XCUIElement {
		app.scrollViews.firstMatch
	}

	var searchField: XCUIElement {
		app.searchFields.firstMatch
	}

	func card(_ breedId: String) -> XCUIElement {
		app.descendants(matching: .any).matching(.breedCard(.container(id: breedId))).firstMatch
	}

	func favoriteButton(_ breedId: String) -> XCUIElement {
		app.buttons[.breedCard(.favoriteButton(id: breedId))]
	}

	func search(_ query: String) {
		XCTAssertTrue(searchField.waitForExistence(timeout: .uiTimeout))
		searchField.tap()
		searchField.typeText(query)
	}

	@discardableResult
	func openBreed(_ breedId: String) -> BreedDetailsScreen {
		let card = card(breedId)
		XCTAssertTrue(card.waitForExistence(timeout: .uiTimeout))
		card.tap()

		return BreedDetailsScreen(app: app)
	}

	func toggleFavorite(_ breedId: String) {
		let button = favoriteButton(breedId)
		XCTAssertTrue(button.waitForExistence(timeout: .uiTimeout))
		button.tap()
	}
}

@MainActor
struct TabBar {
	let app: XCUIApplication

	@discardableResult
	func openBreeds() -> BreedGridScreen {
		app.tabBars.buttons["Breeds"].tap()
		return BreedGridScreen(app: app)
	}

	@discardableResult
	func openFavorites() -> BreedGridScreen {
		app.tabBars.buttons["Favorites"].tap()
		return BreedGridScreen(app: app)
	}
}
