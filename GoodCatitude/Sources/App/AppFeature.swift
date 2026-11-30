//
//  AppFeature.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Foundation

@Reducer
struct AppFeature {
	enum Tab: String {
		case breeds = "breeds"
		case favorites = "favorites"
	}

	@ObservableState
	struct State: Equatable {
		let tabs: [Tab] = [.breeds, .favorites]
		var selectedTab: Tab = .breeds
		var search = BreedSearchFeature.State()
		var favorites = FavoriteBreedsFeature.State()
	}

	enum Action: BindableAction {
		case binding(BindingAction<State>)
		case search(BreedSearchFeature.Action)
		case favorites(FavoriteBreedsFeature.Action)
	}

	var body: some ReducerOf<Self> {
		BindingReducer()

		Scope(state: \.search, action: \.search) {
			BreedSearchFeature()
		}

		Scope(state: \.favorites, action: \.favorites) {
			FavoriteBreedsFeature()
		}
	}
}
