//
//  BreedListItemView.swift
//  GoodCatitude
//
//  Created by Ivo Pereira Vilas Boas on 30/11/2026.
//

import SwiftUI

struct BreedListItemView: View {
	enum Action: Equatable {
		case favorite
		case card
	}

	let breed: CatBreed
	let onAction: (Action) -> Void

	init(breed: CatBreed, onAction: @escaping (Action) -> Void) {
		self.breed = breed
		self.onAction = onAction
	}

	var body: some View {
		VStack(alignment: .center, spacing: .spacingS) {
			Color.clear
				.aspectRatio(1, contentMode: .fit)
				.overlay {
					BreedImageView(imageId: breed.referenceImageId, pointSize: .thumbnailSize) {
						placeholder
					}
				}
				.clipShape(.circle)
				.overlay(alignment: .bottomTrailing) { favoriteButton }

			VStack(spacing: .spacingXXS) {
				Text(breed.name)
					.font(.headline)
					.foregroundStyle(.primary)

				if let originText {
					Text(originText)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
			.multilineTextAlignment(.center)
			.lineLimit(1)
			.minimumScaleFactor(.textMinimumScaleFactor)
		}
		.contentShape(.rect)
		.onTapGesture { onAction(.card) }
		.sensoryFeedback(.impact(weight: .light), trigger: breed.isFavorite)
		.accessibilityElement(children: .contain)
		.accessibilityIdentifier(.breedCard(.container(id: breed.id)))
	}

	private var favoriteButton: some View {
		Button { onAction(.favorite) } label: {
			Image(systemName: breed.isFavorite ? "heart.fill" : "heart")
				.resizable()
				.scaledToFit()
				.contentTransition(.symbolEffect(.replace))
				.symbolEffect(.bounce, value: breed.isFavorite)
				.frame(width: .favoriteIconSize, height: .favoriteIconSize)
				.foregroundStyle(.red)
				.padding(.spacingS)
				.background(.white, in: .circle)
				.shadow(
					color: .favoriteBadgeShadow,
					radius: .favoriteBadgeShadowRadius,
					x: 0,
					y: .favoriteBadgeShadowY
				)
		}
		.buttonStyle(.plain)
		.accessibilityLabel(breed.isFavorite ? "Remove from favorites" : "Add to favorites")
		.accessibilityAddTraits(breed.isFavorite ? .isSelected : [])
		.accessibilityIdentifier(.breedCard(.favoriteButton(id: breed.id)))
	}

	private var placeholder: some View {
		Color.breedPlaceholder
	}
}

// MARK: - Loading
extension BreedListItemView {
	struct Loading: View {
		var body: some View {
			VStack(alignment: .center, spacing: .spacingS) {
				Circle()
					.fill(Color.breedPlaceholder)
					.aspectRatio(1, contentMode: .fit)

				VStack(spacing: .spacingXXS) {
					Text(verbatim: "Breed name")
						.font(.headline)

					Text(verbatim: "Origin")
						.font(.subheadline)
				}
				.lineLimit(1)
				.redacted(reason: .placeholder)
			}
			.phaseAnimator([false, true]) { content, isDimmed in
				content.opacity(isDimmed ? .skeletonDimmedOpacity : 1)
			} animation: { _ in
				.easeInOut(duration: .skeletonPulseDuration)
			}
		}
	}
}

// MARK: Helpers
private extension BreedListItemView {
	var originText: String? {
		guard let origin = breed.origin else { return nil }
		guard let flag = breed.flagEmoji else { return origin }
		return "\(flag) \(origin)"
	}
}

// MARK: - Constants
private extension CGFloat {
	static let thumbnailSize: Self = 200
	static let favoriteIconSize: Self = 12
	static let favoriteBadgeShadowRadius: Self = 2
	static let favoriteBadgeShadowY: Self = 2
	static let textMinimumScaleFactor: Self = 0.6
}

private extension Double {
	static let skeletonDimmedOpacity: Self = 0.4
	static let skeletonPulseDuration: Self = 0.8
}

private extension Color {
	static let favoriteBadgeShadow: Self = .black.opacity(0.16)
	static let breedPlaceholder: Self = Color(.systemGray5)
}

// MARK: - Previews
#if DEBUG
#Preview {
	@Previewable @State var isFavorite: Bool = false

	BreedListItemView(
		breed: CatBreed(
			id: "1",
			name: "Abyssinian",
			countryCode: "EG",
			origin: "Egypt",
			description: nil,
			lifespan: "15",
			temperament: "",
			isFavorite: isFavorite,
			referenceImageId: "1"
		),
		onAction: { action in
			switch action {
			case .favorite: isFavorite.toggle()
			case .card: break
			}
		}
	)
	.frame(width: 180)
}

#Preview("Loading") {
	BreedListItemView.Loading()
		.frame(width: 180)
}
#endif
