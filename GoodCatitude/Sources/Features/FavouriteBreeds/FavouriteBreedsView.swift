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
		repeating: GridItem(.flexible(), spacing: .spacingM),
		count: .gridColumnCount
	)

	var body: some View {
		NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
			ScrollView {
				LazyVGrid(columns: gridColumns, spacing: .spacingM) {
					ForEach(store.breeds) { breed in
						NavigationLink(state: FavouriteBreedsFeature.Path.State.details(BreedDetailsFeature.State(breed: breed))) {
							CatBreedEntryView(breed: breed, showLifespan: true)
								.frame(maxHeight: .infinity, alignment: .top)
								.overlay(alignment: .topTrailing) {
									Button {
										send(.favouriteTapped(id: breed.id, isFavourite: !breed.isFavourite))
									} label: {
										Image(systemName: breed.isFavourite ? .favouriteIcon : .notFavouriteIcon)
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
			.navigationTitle("Favourites")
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
	static let favouriteIcon: Self = "heart.fill"
	static let notFavouriteIcon: Self = "heart"
}

// MARK: - Preview
#if DEBUG
#Preview {
	FavouriteBreedsView(
		store: Store(initialState: FavouriteBreedsFeature.State()) {
			FavouriteBreedsFeature()
		}
	)
}
#endif
