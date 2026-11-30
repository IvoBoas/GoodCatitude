//
//  BreedSearchUITests.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

final class BreedSearchUITests: UITestCase {
	func testLaunch_ShowsFirstPageOfBreeds() {
		let app = launchApp()
		let breeds = BreedGridScreen(app: app)

		XCTAssertTrue(app.navigationBars["Breeds"].waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(breeds.card("abys").waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(breeds.card("abys").staticTexts["Abyssinian"].exists)
	}

	func testScrolling_LoadsNextPage() {
		let breeds = BreedGridScreen(app: launchApp())
		XCTAssertTrue(breeds.card("abys").waitForExistence(timeout: .uiTimeout))

		XCTAssertTrue(breeds.scrollView.scrollUntilHittable(breeds.card("sphy")))
	}

	func testSearch_FiltersBreeds() {
		let breeds = BreedGridScreen(app: launchApp())
		XCTAssertTrue(breeds.card("abys").waitForExistence(timeout: .uiTimeout))

		breeds.search("beng")

		XCTAssertTrue(breeds.card("beng").waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(breeds.card("abys").waitForNonExistence(timeout: .uiTimeout))
	}

	func testSearch_FindsBreedsOutsideLoadedPages() {
		let breeds = BreedGridScreen(app: launchApp())
		XCTAssertTrue(breeds.card("abys").waitForExistence(timeout: .uiTimeout))

		breeds.search("Sphynx")

		XCTAssertTrue(breeds.card("sphy").waitForExistence(timeout: .uiTimeout))
	}

	func testSearch_WithoutResults_ShowsEmptyState() {
		let app = launchApp()
		let breeds = BreedGridScreen(app: app)
		XCTAssertTrue(breeds.card("abys").waitForExistence(timeout: .uiTimeout))

		breeds.search("zzz")

		let noResults = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'No Results'")).firstMatch
		XCTAssertTrue(noResults.waitForExistence(timeout: .uiTimeout))
	}

	func testLoadFailure_ShowsAlertAndEmptyState() {
		let app = launchApp(failingAPI: true)

		let alert = app.alerts.firstMatch
		XCTAssertTrue(alert.waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(alert.staticTexts["No internet connection. Results shown may be outdated."].exists)
		alert.buttons.firstMatch.tap()

		XCTAssertTrue(app.staticTexts["No Breeds"].waitForExistence(timeout: .uiTimeout))
		XCTAssertTrue(app.buttons["Try Again"].exists)
	}
}
