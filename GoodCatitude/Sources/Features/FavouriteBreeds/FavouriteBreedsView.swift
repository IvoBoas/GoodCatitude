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
    repeating: GridItem(.flexible(), spacing: ThemeLayout.spacingM),
    count: .gridColumnCount
  )

  var body: some View {
    ScrollView {
      LazyVGrid(columns: gridColumns, spacing: ThemeLayout.spacingM) {
        ForEach(store.breeds) { breed in
          NavigationLink(state: AppFeature.Path.State.details(BreedDetailsFeature.State(breed: breed))) {
            CatBreedEntryView(breed: breed, showLifespan: true)
              .frame(maxHeight: .infinity, alignment: .top)
              .overlay(alignment: .topTrailing) {
                Button {
                  send(.favouriteTapped(id: breed.id, isFavourite: !breed.isFavourite))
                } label: {
                  Image(systemName: breed.isFavourite ? .favouriteIcon : .notFavouriteIcon)
                    .foregroundStyle(.red)
                    .padding(ThemeLayout.spacingXS)
                }
              }
          }
        }
      }
      .padding(
        leading: ThemeLayout.spacingL,
        bottom: ThemeLayout.spacingL,
        trailing: ThemeLayout.spacingL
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

// MARK: - Constants

private extension Int {
  static let gridColumnCount: Self = 3
}

private extension String {
  static let favouriteIcon: Self = "heart.fill"
  static let notFavouriteIcon: Self = "heart"
}

#if DEBUG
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
#endif
