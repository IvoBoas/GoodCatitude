//
//  XCUIElement+Waiting.swift
//  GoodCatitudeUITests
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import XCTest

extension TimeInterval {
	static let uiTimeout: Self = 5
}

extension XCUIElement {
	@discardableResult
	func waitForSelection(_ isSelected: Bool, timeout: TimeInterval = .uiTimeout) -> Bool {
		wait(for: NSPredicate(format: "isSelected == %@", NSNumber(value: isSelected)), timeout: timeout)
	}

	func scrollUntilHittable(_ element: XCUIElement, maxSwipes: Int = 6) -> Bool {
		for _ in 0..<maxSwipes {
			if element.exists, element.isHittable { return true }
			swipeUp()
		}

		return element.exists && element.isHittable
	}

	private func wait(for predicate: NSPredicate, timeout: TimeInterval) -> Bool {
		let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
		return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
	}
}
