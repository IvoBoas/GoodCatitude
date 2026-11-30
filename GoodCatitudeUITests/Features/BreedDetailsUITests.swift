//
//  BreedDetailsUITests.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

final class BreedDetailsUITests: UITestCase {
	func testTappingBreed_OpensDetails() {
		let app = launchApp()

		let details = BreedGridScreen(app: app).openBreed("beng")

		XCTAssertTrue(details.name.waitForExistence(timeout: .uiTimeout))
		XCTAssertEqual(details.name.label, "Bengal")
		XCTAssertTrue(app.staticTexts["Traits"].exists)
		XCTAssertTrue(app.staticTexts["About"].exists)
	}

	func testFavoritingInDetails_UpdatesBreedList() {
		let app = launchApp()
		let breeds = BreedGridScreen(app: app)

		let details = breeds.openBreed("beng")
		XCTAssertTrue(details.favoriteButton.waitForExistence(timeout: .uiTimeout))
		XCTAssertFalse(details.favoriteButton.isSelected)

		details.favoriteButton.tap()
		XCTAssertTrue(details.favoriteButton.waitForSelection(true))

		details.goBack()
		XCTAssertTrue(breeds.favoriteButton("beng").waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(breeds.favoriteButton("beng").waitForSelection(true))
	}

	func testTappingPhoto_OpensAndClosesFullScreenPhoto() {
		let app = launchApp()

		let details = BreedGridScreen(app: app).openBreed("beng")
		XCTAssertTrue(details.name.waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(app.scrollViews.firstMatch.scrollUntilHittable(details.firstPhoto))

		details.firstPhoto.tap()
		XCTAssertTrue(details.closePhotoButton.waitForExistence(timeout: .uiTimeout))

		details.closePhotoButton.tap()
		XCTAssertTrue(details.closePhotoButton.waitForNonExistence(timeout: .uiTimeout))
		XCTAssertTrue(details.name.exists)
	}
}
