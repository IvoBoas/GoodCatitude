//
//  ContentView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import SwiftUI

struct ContentView: View {
  @Bindable var store: StoreOf<AppFeature>

  var body: some View {
    NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
      TabView(selection: $store.selectedTab) {
        BreedSearchView(store: store.scope(state: \.search, action: \.search))
          .tabItem {
            Label("Breeds", systemImage: "cat")
          }
          .toolbarBackground(.visible, for: .tabBar)
          .tag(AppFeature.Tab.breeds)

        FavouriteBreedsView(store: store.scope(state: \.favourites, action: \.favourites))
          .tabItem {
            Label("Favourites", systemImage: "heart")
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

#Preview {
  ContentView(
    store: Store(initialState: AppFeature.State()) {
      AppFeature()
    } withDependencies: {
      $0.breedSearchEnvironment = BreedSearchEnvironment.preview
    }
  )
  .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
