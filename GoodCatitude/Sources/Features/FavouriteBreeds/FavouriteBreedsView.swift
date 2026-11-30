//
//  FavouriteBreedsView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import SwiftUI

@ViewAction(for: FavouriteBreedsFeature.self)
struct FavouriteBreedsView: View {
  @Bindable var store: StoreOf<FavouriteBreedsFeature>

  private let gridColumns: [GridItem] = Array(
    repeating: GridItem(.flexible(), spacing: 16),
    count: 3
  )

  var body: some View {
    ScrollView {
      LazyVGrid(columns: gridColumns, spacing: 16) {
        ForEach(store.breeds) { breed in
          NavigationLink(state: AppFeature.Path.State.details(BreedDetailsFeature.State(breed: breed))) {
            CatBreedEntryView(breed: breed, showLifespan: true)
              .frame(maxHeight: .infinity, alignment: .top)
              .overlay(alignment: .topTrailing) {
                Button {
                  send(.favouriteTapped(id: breed.id, isFavourite: !breed.isFavourite))
                } label: {
                  Image(systemName: breed.isFavourite ? "heart.fill" : "heart")
                    .foregroundStyle(.red)
                    .padding(4)
                }
              }
          }
        }
      }
      .padding(
        leading: 24,
        bottom: 24,
        trailing: 24
      )

      if store.isLoading {
        ProgressView()
      }
    }
    .scrollIndicators(.hidden)
    .onAppear { send(.onAppear) }
    .refreshable { send(.reload) }
  }
}

#Preview {
  FavouriteBreedsView(
    store: Store(initialState: FavouriteBreedsFeature.State()) {
      FavouriteBreedsFeature()
    } withDependencies: {
      $0.breedSearchEnvironment = BreedSearchEnvironment.preview
      $0.favouriteBreedsEnvironment = FavouriteBreedsEnvironment.preview
    }
  )
}
