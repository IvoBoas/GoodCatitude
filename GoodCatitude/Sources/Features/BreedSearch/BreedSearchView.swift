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
    repeating: GridItem(.flexible(), spacing: .spacingM),
    count: .gridColumnCount
  )

  var body: some View {
    NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
      VStack(spacing: .spacingM) {
        TextField("Search breeds", text: $store.searchQuery)
          .textFieldStyle(.roundedBorder)
          .autocorrectionDisabled()
          .padding(horizontal: .spacingL)

        ScrollView {
          LazyVGrid(columns: gridColumns, spacing: .spacingM) {
            ForEach(store.breeds) { breed in
              BreedItemView(breed: breed) {
                send(.favouriteTapped(id: breed.id, isFavourite: !breed.isFavourite))
              }
              .onAppear { send(.breedAppeared(id: breed.id)) }
            }
          }
          .padding(
            leading: .spacingL,
            bottom: .spacingL,
            trailing: .spacingL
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
      .navigationTitle("Breeds")
    } destination: { store in
			switch store.case {
			case let .details(store): BreedDetailsView(store: store)
			}
    }
  }
}

private struct BreedItemView: View {
  let breed: CatBreed
  let onFavouriteTapped: () -> Void

  var body: some View {
    NavigationLink(state: BreedSearchFeature.Path.State.details(BreedDetailsFeature.State(breed: breed))) {
      CatBreedEntryView(breed: breed, showLifespan: false)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) {
          Button(action: onFavouriteTapped) {
            Image(systemName: breed.isFavourite ? .favouriteIcon : .notFavouriteIcon)
              .foregroundStyle(.red)
              .padding(.spacingXS)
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

// MARK: - Preview
#if DEBUG
#Preview {
  BreedSearchView(
    store: Store(initialState: BreedSearchFeature.State()) {
      BreedSearchFeature()
    }
  )
}
#endif
