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
    repeating: GridItem(.flexible(), spacing: 16),
    count: 3
  )

  var body: some View {
    VStack(spacing: 16) {
      TextField("Search breeds", text: $store.searchQuery)
        .textFieldStyle(.roundedBorder)
        .autocorrectionDisabled()
        .padding(horizontal: 24)

      ScrollView {
        LazyVGrid(columns: gridColumns, spacing: 16) {
          ForEach(store.breeds) { breed in
            BreedItemView(breed: breed) {
              send(.favouriteTapped(id: breed.id, isFavourite: !breed.isFavourite))
            }
            .onAppear { send(.breedAppeared(id: breed.id)) }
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
            Image(systemName: breed.isFavourite ? "heart.fill" : "heart")
              .foregroundStyle(.red)
              .padding(4)
          }
        }
    }
    .buttonStyle(.borderless)
  }
}

#Preview {
  BreedSearchView(
    store: Store(initialState: BreedSearchFeature.State()) {
      BreedSearchFeature()
    } withDependencies: {
      $0.breedSearchEnvironment = BreedSearchEnvironment.preview
    }
  )
}
