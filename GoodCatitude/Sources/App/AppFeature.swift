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
		case favourites = "favourites"
	}

	@ObservableState
	struct State: Equatable {
		let tabs: [Tab] = [.breeds, .favourites]
		var selectedTab: Tab = .breeds
		var search = BreedSearchFeature.State()
		var favourites = FavouriteBreedsFeature.State()
	}

	enum Action: BindableAction {
		case binding(BindingAction<State>)
		case search(BreedSearchFeature.Action)
		case favourites(FavouriteBreedsFeature.Action)
	}

	var body: some ReducerOf<Self> {
		BindingReducer()

		Scope(state: \.search, action: \.search) {
			BreedSearchFeature()
		}

		Scope(state: \.favourites, action: \.favourites) {
			FavouriteBreedsFeature()
		}

		Reduce { state, action in
			switch action {
			case let .search(.delegate(action)): searchBody(action, state: &state)
			case let .favourites(.delegate(action)): favouritesBody(action, state: &state)
			case .binding, .search, .favourites: .none
			}
		}
	}
}

// MARK: Bodies
private extension AppFeature {
	func searchBody(_ action: BreedSearchFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case let .didToggleFavourite(id, isFavourite):
			return .send(.favourites(.view(.favouriteTapped(id: id, isFavourite: isFavourite))))

		case .didUpdateFavourite:
			return .send(.favourites(.view(.reload)))
		}
	}

	func favouritesBody(_ action: FavouriteBreedsFeature.Action.DelegateAction, state: inout State) -> EffectOf<Self> {
		switch action {
		case let .didUpdateFavourites(favourites):
			for index in state.search.breeds.indices {
				state.search.breeds[index].isFavourite = favourites.contains { $0.id == state.search.breeds[index].id }
			}

			return .none
		}
	}
}
