//
//  LaunchUITests.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import XCTest

final class LaunchUITests: UITestCase {
	override class var runsForEachTargetApplicationUIConfiguration: Bool {
		true
	}

	func testLaunch() {
		let app = launchApp()
		XCTAssertTrue(BreedGridScreen(app: app).card("abys").waitForExistence(timeout: .uiTimeout))

		let attachment = XCTAttachment(screenshot: app.screenshot())
		attachment.name = "Launch Screen"
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
