//
//  AppView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import SwiftUI

struct AppView: View {
	@Bindable var store: StoreOf<AppFeature>

	var body: some View {
		TabView(selection: $store.selectedTab) {
			ForEach(store.tabs, id: \.self) { tab in
				Tab(tab.title, systemImage: tab.icon, value: tab) {
					tabContent(for: tab)
				}
			}
		}
	}

	@ViewBuilder
	private func tabContent(for tab: AppFeature.Tab) -> some View {
		switch tab {
		case .breeds: BreedSearchView(store: store.scope(state: \.search, action: \.search))
		case .favourites: FavouriteBreedsView(store: store.scope(state: \.favourites, action: \.favourites))
		}
	}
}

// MARK: Presentation
private extension AppFeature.Tab {
	var title: String {
		switch self {
		case .breeds: "Breeds"
		case .favourites: "Favourites"
		}
	}

	var icon: String {
		switch self {
		case .breeds: "cat"
		case .favourites: "heart"
		}
	}
}

// MARK: - Previews
#if DEBUG
#Preview {
	AppView(
		store: Store(initialState: AppFeature.State()) {
			AppFeature()
		}
	)
}
#endif
