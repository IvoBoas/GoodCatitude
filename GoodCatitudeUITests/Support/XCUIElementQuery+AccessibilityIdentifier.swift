//
//  XCUIElementQuery+AccessibilityIdentifier.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

extension XCUIElementQuery {
	subscript(_ identifier: AccessibilityIdentifier) -> XCUIElement {
		self[identifier.value]
	}

	func matching(_ identifier: AccessibilityIdentifier) -> XCUIElementQuery {
		matching(identifier: identifier.value)
	}
}
