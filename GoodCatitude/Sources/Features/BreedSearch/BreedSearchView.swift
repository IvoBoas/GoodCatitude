//
//  BreedSearchView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import SwiftUI

@ViewAction(for: BreedSearchFeature.self)
struct BreedSearchView: View {
  @Bindable var store: StoreOf<BreedSearchFeature>

  private let gridColumns: [GridItem] = Array(
    repeating: GridItem(.flexible(), spacing: ThemeLayout.spacingM),
    count: .gridColumnCount
  )

  var body: some View {
    VStack(spacing: ThemeLayout.spacingM) {
      TextField("Search breeds", text: $store.searchQuery)
        .textFieldStyle(.roundedBorder)
        .autocorrectionDisabled()
        .padding(horizontal: ThemeLayout.spacingL)

      ScrollView {
        LazyVGrid(columns: gridColumns, spacing: ThemeLayout.spacingM) {
          ForEach(store.breeds) { breed in
            BreedItemView(breed: breed) {
              send(.favouriteTapped(id: breed.id, isFavourite: !breed.isFavourite))
            }
            .onAppear { send(.breedAppeared(id: breed.id)) }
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
      .refreshable { send(.reload) }
    }
    .onAppear { send(.onAppear) }
    .alert($store.scope(state: \.alert, action: \.alert))
  }
}

private struct BreedItemView: View {
  let breed: CatBreed
  let onFavouriteTapped: () -> Void

  var body: some View {
    NavigationLink(state: AppFeature.Path.State.details(BreedDetailsFeature.State(breed: breed))) {
      CatBreedEntryView(breed: breed, showLifespan: false)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) {
          Button(action: onFavouriteTapped) {
            Image(systemName: breed.isFavourite ? .favouriteIcon : .notFavouriteIcon)
              .foregroundStyle(.red)
              .padding(ThemeLayout.spacingXS)
          }
        }
    }
    .buttonStyle(.borderless)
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
  BreedSearchView(
    store: Store(initialState: BreedSearchFeature.State()) {
      BreedSearchFeature()
    } withDependencies: {
      $0.breedSearchEnvironment = BreedSearchEnvironment.preview
    }
  )
}
#endif
