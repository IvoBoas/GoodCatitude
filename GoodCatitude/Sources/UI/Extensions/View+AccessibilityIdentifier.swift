//
//  View+AccessibilityIdentifier.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import SwiftUI

private struct AccessibilityIdentifierModifier: ViewModifier {
	let identifier: AccessibilityIdentifier

	func body(content: Content) -> some View {
		content.accessibilityIdentifier(identifier.value)
	}
}

extension View {
	func accessibilityIdentifier(_ identifier: AccessibilityIdentifier) -> some View {
		modifier(AccessibilityIdentifierModifier(identifier: identifier))
	}
}
