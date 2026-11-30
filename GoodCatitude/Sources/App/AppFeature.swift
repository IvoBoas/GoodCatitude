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

		Reduce { state, action in
			switch action {
			case let .search(.delegate(action)): searchBody(action, state: &state)
			case let .favorites(.delegate(action)): favoritesBody(action, state: &state)
			case .binding, .search, .favorites: .none
			}
		}
	}
}

// MARK: Bodies
private extension AppFeature {
	func searchBody(_ action: BreedSearchFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case let .didToggleFavorite(id, isFavorite):
			return .send(.favorites(.view(.favoriteTapped(id: id, isFavorite: isFavorite))))

		case .didUpdateFavorite:
			return .send(.favorites(.view(.reload)))
		}
	}

	func favoritesBody(_ action: FavoriteBreedsFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case let .didUpdateFavorites(favorites):
			for index in state.search.breeds.indices {
				state.search.breeds[index].isFavorite = favorites.contains { $0.id == state.search.breeds[index].id }
			}

			return .none
		}
	}
}
