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
			screenContent
				.task { await send(.task).finish() }
				.onAppear { send(.onAppear) }
				.alert($store.scope(state: \.alert, action: \.alert))
				.navigationTitle("Breeds")
		} destination: { store in
			switch store.case {
			case let .details(store): BreedDetailsView(store: store)
			}
		}
	}

	private var screenContent: some View {
		ScrollView(.vertical) {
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

				ForEach(0..<skeletonCount, id: \.self) { _ in
					BreedListItemView.Loading()
				}
			}
			.padding(.spacingL)
		}
		.scrollIndicators(.hidden)
		.overlay {
			if isEmpty {
				emptyState
			}
		}
		.refreshable { send(.reload) }
		.searchable(text: $store.searchQuery, prompt: "Search breeds")
		.autocorrectionDisabled()
	}

	@ViewBuilder
	private var emptyState: some View {
		if store.searchQuery.isEmpty {
			ContentUnavailableView {
				Label("No Breeds", systemImage: "cat")
			} description: {
				Text("Breeds couldn't be loaded. Check your connection and try again.")
			} actions: {
				Button("Try Again") { send(.reload) }
					.buttonStyle(.bordered)
			}
		} else {
			ContentUnavailableView.search(text: store.searchQuery)
		}
	}
}

// MARK: - Helpers
private extension BreedSearchView {
	var isEmpty: Bool {
		store.breeds.isEmpty && store.loading == nil
	}

	var skeletonCount: Int {
		guard store.loading != nil else { return 0 }
		return store.breeds.isEmpty ? initialSkeletonCount : paginationSkeletonCount
	}

	var initialSkeletonCount: Int {
		.initialSkeletonRows * .gridColumnCount
	}

	var paginationSkeletonCount: Int {
		.gridColumnCount - store.breeds.count % .gridColumnCount
	}
}

// MARK: - Constants
private extension Int {
	static let gridColumnCount: Self = 3
	static let initialSkeletonRows: Self = 4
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
