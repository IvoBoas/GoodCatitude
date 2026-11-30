//
//  UITestCase.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

@MainActor
class UITestCase: XCTestCase {
	enum LaunchArgument {
		static let uiTesting = "-ui-testing"
		static let failingAPI = "-ui-testing-failing-api"
	}

	@discardableResult
	func launchApp(failingAPI: Bool = false) -> XCUIApplication {
		continueAfterFailure = false

		let app = XCUIApplication()
		app.launchArguments = [LaunchArgument.uiTesting]

		if failingAPI {
			app.launchArguments.append(LaunchArgument.failingAPI)
		}

		app.launch()

		return app
	}
}
