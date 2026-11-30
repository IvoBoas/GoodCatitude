//
//  BreedDetailsView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import SwiftUI

@ViewAction(for: BreedDetailsFeature.self)
struct BreedDetailsView: View {
	@ScaledMetric(relativeTo: .largeTitle) private var nameFontSize: CGFloat = 30
	@ScaledMetric(relativeTo: .subheadline) private var chipFontSize: CGFloat = 14
	@ScaledMetric(relativeTo: .title2) private var heartIconSize: CGFloat = 26
	@Namespace private var photoTransition

	@Bindable var store: StoreOf<BreedDetailsFeature>

	private let photoColumns: [GridItem] = Array(
		repeating: GridItem(.flexible(), spacing: .photoGridSpacing),
		count: .gridColumnCount
	)

	var body: some View {
		ScrollView(.vertical) {
			VStack(spacing: 0) {
				heroImage

				contentSheet
			}
		}
		.scrollIndicators(.hidden)
		.background(Color.sheetBackground)
		.ignoresSafeArea(edges: .top)
		.toolbarBackground(.hidden, for: .navigationBar)
		.toolbar(.hidden, for: .tabBar)
		.task { await send(.task).finish() }
		.onAppear { send(.onAppear) }
		.alert($store.scope(state: \.alert, action: \.alert))
		.fullScreenCover(item: $store.scope(state: \.route, action: \.route), content: routeContent)
	}

	private var heroImage: some View {
		Color.imagePlaceholder
			.frame(height: .heroHeight)
			.overlay {
				BreedImageView(imageId: store.breed.referenceImageId, pointSize: .heroImageSize) {
					Color.imagePlaceholder
				}
			}
			.clipped()
			.visualEffect { content, proxy in
				let minY = proxy.frame(in: .scrollView).minY
				let overscroll = max(minY, 0)
				let parallaxOffset = -min(minY, 0) * .heroParallaxFactor

				return content
					.scaleEffect((.heroHeight + overscroll) / .heroHeight, anchor: .bottom)
					.offset(y: parallaxOffset)
			}
	}

	private var contentSheet: some View {
		VStack(alignment: .leading, spacing: .spacingM) {
			header

			statCards

			temperamentChips

			traitsCard

			if let description = store.breed.description {
				BreedAboutCard(text: description)
			}

			photosSection

			wikipediaButton
		}
		.padding(top: .spacingL, leading: .spacingM, bottom: .sheetBottomPadding, trailing: .spacingM)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(
			Color.sheetBackground,
			in: .rect(topLeadingRadius: .radiusXL, topTrailingRadius: .radiusXL)
		)
		.padding(.top, .sheetOverlap)
	}

	@ViewBuilder
	private func routeContent(for store: StoreOf<BreedDetailsFeature.Route>) -> some View {
		switch store.case {
		case let .photo(id):
			selectedPhoto(id: id)
				.navigationTransition(.zoom(sourceID: id, in: photoTransition))
		}
	}
}

// MARK: Header
private extension BreedDetailsView {
	var header: some View {
		HStack(alignment: .top, spacing: .headerSpacing) {
			VStack(alignment: .leading, spacing: .spacingXXS) {
				Text(store.breed.name)
					.font(.system(size: nameFontSize, weight: .bold))
					.foregroundStyle(.primary)
					.accessibilityIdentifier(.breedDetails(.name))

				if let originText = store.breed.originText {
					Text(originText)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)

			favoriteButton
		}
	}

	var favoriteButton: some View {
		Button { send(.favoriteTapped) } label: {
			Image(systemName: store.breed.isFavorite ? "heart.fill" : "heart")
				.font(.system(size: heartIconSize))
				.foregroundStyle(store.breed.isFavorite ? Color.red : Color.primary)
				.contentTransition(.symbolEffect(.replace))
				.symbolEffect(.bounce, value: store.breed.isFavorite)
				.frame(width: .favoriteButtonSize, height: .favoriteButtonSize)
				.background(Color.cardBackground, in: .circle)
				.shadow(color: .favoriteButtonShadow, radius: .favoriteButtonShadowRadius, y: .favoriteButtonShadowY)
		}
		.buttonStyle(.plain)
		.sensoryFeedback(.impact(weight: .light), trigger: store.breed.isFavorite)
		.accessibilityLabel(store.breed.isFavorite ? "Remove from favorites" : "Add to favorites")
		.accessibilityAddTraits(store.breed.isFavorite ? .isSelected : [])
		.accessibilityIdentifier(.breedDetails(.favoriteButton))
	}
}

// MARK: Stats
private extension BreedDetailsView {
	@ViewBuilder
	var statCards: some View {
		let stats = store.breed.stats

		if !stats.isEmpty {
			HStack(alignment: .top, spacing: .spacingS) {
				ForEach(stats, id: \.label) { stat in
					VStack(alignment: .leading, spacing: .statSpacing) {
						Text(stat.label)
							.font(.caption)
							.foregroundStyle(.secondary)

						Text(stat.value)
							.font(.headline)
							.foregroundStyle(.primary)
							.lineLimit(.statValueLineLimit)
					}
					.padding(vertical: .statVerticalPadding, horizontal: .statHorizontalPadding)
					.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
					.background(Color.cardBackground, in: .rect(cornerRadius: .radiusStat))
				}
			}
			.fixedSize(horizontal: false, vertical: true)
		}
	}
}

// MARK: Temperament
private extension BreedDetailsView {
	@ViewBuilder
	var temperamentChips: some View {
		let temperaments = store.breed.temperaments

		if !temperaments.isEmpty {
			FlowLayout(spacing: .chipSpacing) {
				ForEach(temperaments, id: \.self) { temperament in
					Text(temperament)
						.font(.system(size: chipFontSize))
						.foregroundStyle(.primary)
						.padding(vertical: .chipVerticalPadding, horizontal: .chipHorizontalPadding)
						.background(Color.cardBackground, in: .capsule)
				}
			}
		}
	}
}

// MARK: Traits
private extension BreedDetailsView {
	@ViewBuilder
	var traitsCard: some View {
		let traits = store.breed.traits

		if !traits.isEmpty {
			VStack(alignment: .leading, spacing: .traitRowSpacing) {
				Text("Traits")
					.font(.headline)

				ForEach(traits, id: \.label) { trait in
					traitRow(trait)
				}
			}
			.padding(.spacingM)
			.frame(maxWidth: .infinity, alignment: .leading)
			.background(Color.cardBackground, in: .rect(cornerRadius: .radiusCard))
		}
	}

	func traitRow(_ trait: CatBreed.Trait) -> some View {
		VStack(spacing: .traitBarSpacing) {
			HStack {
				Text(trait.label)
					.foregroundStyle(.primary)

				Spacer()

				Text("\(trait.value)/\(Int.maxTraitValue)")
					.foregroundStyle(.secondary)
			}
			.font(.subheadline)

			Capsule()
				.fill(Color.traitTrack)
				.frame(height: .traitBarHeight)
				.overlay(alignment: .leading) {
					GeometryReader { proxy in
						Capsule()
							.fill(.tint)
							.frame(width: proxy.size.width * trait.fraction)
					}
				}
		}
		.accessibilityElement(children: .combine)
	}
}

// MARK: Photos
private extension BreedDetailsView {
	@ViewBuilder
	var photosSection: some View {
		let imageIds = store.photoImageIds

		if !imageIds.isEmpty {
			VStack(alignment: .leading, spacing: .photosTitleSpacing) {
				Text("Photos")
					.font(.headline)
					.padding(.horizontal, .spacingXS)

				LazyVGrid(columns: photoColumns, spacing: .photoGridSpacing) {
					ForEach(imageIds, id: \.self) { imageId in
						Button { send(.photoTapped(id: imageId)) } label: {
							Color.imagePlaceholder
								.aspectRatio(1, contentMode: .fit)
								.overlay {
									BreedImageView(imageId: imageId, pointSize: .photoImageSize) {
										Color.imagePlaceholder
									}
								}
								.clipped()
								.matchedTransitionSource(id: imageId, in: photoTransition)
						}
						.buttonStyle(.plain)
						.accessibilityLabel("Photo")
						.accessibilityIdentifier(.breedDetails(.photo))
					}
				}
				.clipShape(.rect(cornerRadius: .radiusCard))
			}
		}
	}

	func selectedPhoto(id: String) -> some View {
		NavigationStack {
			BreedImageView(imageId: id, pointSize: .selectedPhotoSize, contentMode: .fit) {
				ProgressView()
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity)
			.background(Color.black)
			.toolbar {
				ToolbarItem(placement: .topBarTrailing) {
					Button(role: .close) { store.send(.route(.dismiss)) }
				}
			}
		}
		.environment(\.colorScheme, .dark)
	}
}

// MARK: Wikipedia
private extension BreedDetailsView {
	@ViewBuilder
	var wikipediaButton: some View {
		if let url = store.breed.wikipediaURL.flatMap(URL.init(string:)) {
			Link(destination: url) {
				HStack(spacing: .wikipediaIconSpacing) {
					Text("Read on Wikipedia")
						.font(.headline)

					Image(systemName: "arrow.up.right")
						.font(.subheadline.weight(.semibold))
				}
				.foregroundStyle(.tint)
				.frame(maxWidth: .infinity, minHeight: .wikipediaButtonHeight)
				.background(Color.cardBackground, in: .capsule)
			}
		}
	}
}

// MARK: About card
private struct BreedAboutCard: View {
	let text: String

	@State private var isExpanded = false
	@State private var collapsedHeight: CGFloat = 0
	@State private var fullHeight: CGFloat = 0

	var body: some View {
		VStack(alignment: .leading, spacing: .spacingS) {
			Text("About")
				.font(.headline)

			Text(text)
				.font(.subheadline)
				.foregroundStyle(.primary)
				.lineLimit(isExpanded ? nil : .aboutLineLimit)
				.frame(maxWidth: .infinity, alignment: .leading)
				.background { measurement }

			if isTruncated {
				Button(isExpanded ? "Less" : "More") {
					withAnimation(.snappy) { isExpanded.toggle() }
				}
				.font(.subheadline)
				.foregroundStyle(.tint)
				.buttonStyle(.plain)
			}
		}
		.padding(.spacingM)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.cardBackground, in: .rect(cornerRadius: .radiusCard))
	}

	private var isTruncated: Bool {
		fullHeight > collapsedHeight
	}

	private var measurement: some View {
		ZStack(alignment: .topLeading) {
			Text(text)
				.lineLimit(.aboutLineLimit)
				.onGeometryChange(for: CGFloat.self, of: \.size.height) { collapsedHeight = $0 }

			Text(text)
				.fixedSize(horizontal: false, vertical: true)
				.onGeometryChange(for: CGFloat.self, of: \.size.height) { fullHeight = $0 }
		}
		.font(.subheadline)
		.hidden()
	}
}

// MARK: - Display helpers
private extension CatBreed {
	struct Stat {
		let label: String
		let value: String
	}

	struct Trait {
		let label: String
		let value: Int

		var fraction: CGFloat {
			CGFloat(min(max(value, 0), .maxTraitValue)) / CGFloat(Int.maxTraitValue)
		}
	}

	var originText: String? {
		guard let origin else { return nil }
		guard let flagEmoji else { return origin }

		return "\(flagEmoji) \(origin)"
	}

	var stats: [Stat] {
		[
			Self.formattedRange(lifespan).map { Stat(label: "Lifespan", value: "\($0) yrs") },
			Self.formattedRange(weightMetric).map { Stat(label: "Weight", value: "\($0) kg") },
			shortOriginText.map { Stat(label: "Origin", value: $0) }
		]
		.compactMap { $0 }
	}

	var temperaments: [String] {
		temperament
			.components(separatedBy: ",")
			.map { $0.trimmingCharacters(in: .whitespaces) }
			.filter { !$0.isEmpty }
	}

	var traits: [Trait] {
		[
			("Energy", energyLevel),
			("Affection", affectionLevel),
			("Intelligence", intelligence),
			("Child friendly", childFriendly),
			("Grooming", grooming)
		]
		.compactMap { label, value in value.map { Trait(label: label, value: $0) } }
	}

	private var shortOriginText: String? {
		guard let origin else { return nil }

		let shortOrigin = Self.shortCountryNames[origin] ?? origin
		guard let flagEmoji else { return shortOrigin }

		return "\(flagEmoji) \(shortOrigin)"
	}

	private static let shortCountryNames = [
		"United Kingdom": "UK",
		"United Arab Emirates": "UAE",
		"United States": "US"
	]

	private static func formattedRange(_ value: String?) -> String? {
		guard let value else { return nil }

		let formatted = value
			.replacingOccurrences(of: " ", with: "")
			.replacingOccurrences(of: "-", with: "–")

		return formatted.isEmpty ? nil : formatted
	}
}

// MARK: - Constants
private extension CGFloat {
	static let heroHeight: Self = 460
	static let heroImageSize: Self = 600
	static let heroParallaxFactor: Self = 0.5
	static let sheetOverlap: Self = -40
	static let sheetBottomPadding: Self = 56
	static let headerSpacing: Self = 12
	static let favoriteButtonSize: Self = 48
	static let favoriteButtonShadowRadius: Self = 1.5
	static let favoriteButtonShadowY: Self = 1
	static let statSpacing: Self = 3
	static let statVerticalPadding: Self = 12
	static let statHorizontalPadding: Self = 14
	static let chipSpacing: Self = 6
	static let chipVerticalPadding: Self = 7
	static let chipHorizontalPadding: Self = 13
	static let traitRowSpacing: Self = 14
	static let traitBarSpacing: Self = 6
	static let traitBarHeight: Self = 6
	static let photosTitleSpacing: Self = 10
	static let photoGridSpacing: Self = 3
	static let photoImageSize: Self = 200
	static let selectedPhotoSize: Self = 600
	static let wikipediaIconSpacing: Self = 6
	static let wikipediaButtonHeight: Self = 50
}

private extension Int {
	static let gridColumnCount: Self = 3
	static let maxTraitValue: Self = 5
	static let aboutLineLimit: Self = 4
	static let statValueLineLimit: Self = 2
}

private extension Color {
	static let sheetBackground = Color(.systemGroupedBackground)
	static let cardBackground = Color(.secondarySystemGroupedBackground)
	static let imagePlaceholder = Color(.systemGray5)
	static let traitTrack = Color(.systemFill)
	static let favoriteButtonShadow: Self = .black.opacity(0.06)
}

// MARK: - Previews
#if DEBUG
#Preview {
	let mockBreed = CatBreed(
		id: "1",
		name: "Siamese",
		countryCode: "TH",
		origin: "Thailand",
		description: "Elegant and graceful, the Siamese cat is one of the oldest and most recognizable Asian breeds. Known for their striking blue almond-shaped eyes and color-pointed coat, they are vocal, social and deeply attached to their people. They love to follow their owners around the house and join in on whatever is going on.",
		lifespan: "12 - 15",
		temperament: "Active, Agile, Clever, Sociable, Loving, Energetic",
		isFavorite: true,
		referenceImageId: "1",
		weightMetric: "3 - 5",
		energyLevel: 5,
		affectionLevel: 5,
		intelligence: 5,
		childFriendly: 4,
		grooming: 1,
		wikipediaURL: "https://en.wikipedia.org/wiki/Siamese_cat"
	)

	NavigationStack {
		BreedDetailsView(
			store: Store(initialState: BreedDetailsFeature.State(breed: mockBreed)) {
				BreedDetailsFeature()
			}
		)
	}
}
#endif
