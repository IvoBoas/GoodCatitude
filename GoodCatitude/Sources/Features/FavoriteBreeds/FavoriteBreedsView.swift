//
//  FavoriteBreedsView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import ComposableArchitecture
import SwiftUI

@ViewAction(for: FavoriteBreedsFeature.self)
struct FavoriteBreedsView: View {
	@Bindable var store: StoreOf<FavoriteBreedsFeature>

	private let gridColumns: [GridItem] = Array(
		repeating: GridItem(.flexible(), spacing: .spacingM),
		count: .gridColumnCount
	)

	var body: some View {
		NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
			ScrollView {
				LazyVGrid(columns: gridColumns, spacing: .spacingM) {
					ForEach(store.breeds) { breed in
						BreedListItemView(breed: breed) { action in
							switch action {
							case .favorite: send(.favoriteTapped(id: breed.id, isFavorite: !breed.isFavorite))
							case .card: send(.breedTapped(id: breed.id))
							}
						}
					}

					if store.isLoading, store.breeds.isEmpty {
						ForEach(0..<Int.skeletonCount, id: \.self) { _ in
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
			.overlay {
				if store.breeds.isEmpty, !store.isLoading {
					ContentUnavailableView(
						"No Favorites",
						systemImage: "heart",
						description: Text("Tap the heart on a breed to add it to your favorites.")
					)
				}
			}
			.task { await send(.task).finish() }
			.alert($store.scope(state: \.alert, action: \.alert))
			.navigationTitle("Favorites")
		} destination: { store in
			switch store.case {
			case let .details(store): BreedDetailsView(store: store)
			}
		}
	}
}

// MARK: - Constants
private extension Int {
	static let gridColumnCount: Self = 3
	static let skeletonCount: Self = gridColumnCount * 4
}

// MARK: - Preview
#if DEBUG
#Preview {
	FavoriteBreedsView(
		store: Store(initialState: FavoriteBreedsFeature.State()) {
			FavoriteBreedsFeature()
		}
	)
}
#endif
