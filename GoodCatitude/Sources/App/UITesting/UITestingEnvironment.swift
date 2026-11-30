//
//  UITestingEnvironment.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import Foundation

enum UITestingEnvironment {
	static let launchArgument = "-ui-testing"
	static let failingAPILaunchArgument = "-ui-testing-failing-api"

	static var isEnabled: Bool {
		#if DEBUG
		ProcessInfo.processInfo.arguments.contains(launchArgument)
		#else
		false
		#endif
	}

	static func prepareDependenciesIfNeeded() {
		#if DEBUG
		guard isEnabled else { return }

		let isAPIFailing = ProcessInfo.processInfo.arguments.contains(failingAPILaunchArgument)

		prepareDependencies {
			$0.breedAPIService = isAPIFailing ? .uiTestingFailing : .uiTesting
			$0.imageLoader = .uiTesting
		}
		#endif
	}
}
