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
              BreedListItemView(breed: breed) { action in
                switch action {
                case .favorite: send(.favoriteTapped(id: breed.id, isFavorite: !breed.isFavorite))
                case .card: send(.breedTapped(id: breed.id))
                }
              }
              .onAppear { send(.breedAppeared(id: breed.id)) }
            }

            if store.isLoading {
              ForEach(0..<skeletonCount, id: \.self) { _ in
                BreedListItemView.Loading()
              }
            }
          }
          .padding(
            leading: .spacingL,
            bottom: .spacingL,
            trailing: .spacingL
          )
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

  private var skeletonCount: Int {
    let rows = store.breeds.isEmpty ? Int.initialSkeletonRows : .paginationSkeletonRows
    return rows * .gridColumnCount
  }
}

// MARK: - Constants
private extension Int {
  static let gridColumnCount: Self = 3
  static let initialSkeletonRows: Self = 4
  static let paginationSkeletonRows: Self = 1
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
