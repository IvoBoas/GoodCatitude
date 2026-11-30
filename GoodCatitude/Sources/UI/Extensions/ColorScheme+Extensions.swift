//
//  ColorScheme+Extensions.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import Foundation
import SwiftUI

extension ColorScheme {
	var backgroundColor: Color {
		switch self {
		case .light: .white
		case .dark: .black
		@unknown default: .white
		}
	}

	var foregroundColor: Color {
		switch self {
		case .light: .black
		case .dark: .white
		@unknown default: .black
		}
	}
}
