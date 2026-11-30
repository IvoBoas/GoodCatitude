//
//  BreedDetailsScreen.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

@MainActor
struct BreedDetailsScreen {
	let app: XCUIApplication

	var name: XCUIElement {
		app.staticTexts[.breedDetails(.name)]
	}

	var favoriteButton: XCUIElement {
		app.buttons[.breedDetails(.favoriteButton)]
	}

	var firstPhoto: XCUIElement {
		app.buttons.matching(.breedDetails(.photo)).firstMatch
	}

	var closePhotoButton: XCUIElement {
		app.buttons["Close"]
	}

	func goBack() {
		app.navigationBars.buttons.element(boundBy: 0).tap()
	}
}
