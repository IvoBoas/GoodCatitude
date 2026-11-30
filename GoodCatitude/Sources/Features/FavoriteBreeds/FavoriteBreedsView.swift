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
						NavigationLink(state: FavoriteBreedsFeature.Path.State.details(BreedDetailsFeature.State(breed: breed))) {
							CatBreedEntryView(breed: breed, showLifespan: true)
								.frame(maxHeight: .infinity, alignment: .top)
								.overlay(alignment: .topTrailing) {
									Button {
										send(.favoriteTapped(id: breed.id, isFavorite: !breed.isFavorite))
									} label: {
										Image(systemName: breed.isFavorite ? .favoriteIcon : .notFavoriteIcon)
											.foregroundStyle(.red)
											.padding(.spacingXS)
									}
								}
						}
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
			.onAppear { send(.onAppear) }
			.refreshable { send(.reload) }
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
}

private extension String {
	static let favoriteIcon: Self = "heart.fill"
	static let notFavoriteIcon: Self = "heart"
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
