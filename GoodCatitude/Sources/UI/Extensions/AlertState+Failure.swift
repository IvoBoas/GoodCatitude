//
//  AlertState+Failure.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture

extension AlertState {
	static func failure(message: String) -> Self {
		AlertState {
			TextState(message)
		}
	}
}
