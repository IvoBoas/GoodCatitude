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
    NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
      TabView(selection: $store.selectedTab) {
        BreedSearchView(store: store.scope(state: \.search, action: \.search))
          .tabItem {
            Label("Breeds", systemImage: .breedsTabIcon)
          }
          .toolbarBackground(.visible, for: .tabBar)
          .tag(AppFeature.Tab.breeds)

        FavouriteBreedsView(store: store.scope(state: \.favourites, action: \.favourites))
          .tabItem {
            Label("Favourites", systemImage: .favouritesTabIcon)
          }
          .toolbarBackground(.visible, for: .tabBar)
          .tag(AppFeature.Tab.favourites)
      }
      .navigationTitle(store.selectedTab.rawValue)
    } destination: { store in
      destination(for: store)
    }
  }

  @ViewBuilder
  private func destination(for store: StoreOf<AppFeature.Path>) -> some View {
    switch store.case {
    case let .details(store): BreedDetailsView(store: store)
    }
  }
}

// MARK: - Constants

private extension String {
  static let breedsTabIcon: Self = "cat"
  static let favouritesTabIcon: Self = "heart"
}

#if DEBUG
#Preview {
  AppView(
    store: Store(initialState: AppFeature.State()) {
      AppFeature()
    } withDependencies: {
      $0.breedSearchEnvironment = BreedSearchEnvironment.preview
    }
  )
  .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
#endif
