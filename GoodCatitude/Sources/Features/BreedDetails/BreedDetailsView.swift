//
//  BreedDetailsView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 15/12/2024.
//

import ComposableArchitecture
import Kingfisher
import SwiftUI

@ViewAction(for: BreedDetailsFeature.self)
struct BreedDetailsView: View {
	@Environment(\.colorScheme) var scheme

	@Bindable var store: StoreOf<BreedDetailsFeature>

	@State var subscriptionExpanded: Bool = false

	var body: some View {
		ScrollView {
			heroCard(source: store.breed.image)
				.clipShape(.rect(cornerRadius: .radiusL))
				.visualEffect { content, proxy in
					content.offset(y: -max(proxy.frame(in: .scrollView).minY, 0))
				}

			VStack(spacing: .spacingM) {
				HStack(spacing: 0) {
					VStack(alignment: .leading, spacing: .spacingXS) {
						Text(store.breed.name)
							.font(.title3)
							.foregroundStyle(.black)

						if let origin = countryOriginValue(for: store.breed) {
							Text("Origin: \(origin)")
								.font(.footnote)
								.foregroundStyle(.black)
						}

						Text("Lifespan: \(store.breed.lifespan) years")
							.font(.footnote)
							.foregroundStyle(.black)
					}

					Spacer()

					Button { send(.favoriteTapped) } label: {
						Image(systemName: store.breed.isFavorite ? .favoriteIcon : .notFavoriteIcon)
							.resizable()
							.scaledToFit()
							.frame(width: .favoriteIconSize, height: .favoriteIconSize)
							.foregroundStyle(.red)
					}
				}
				.frame(maxWidth: .infinity)
				.padding(vertical: .spacingS)
				.padding(horizontal: .spacingM)
				.background(.white)
				.clipShape(RoundedRectangle(cornerRadius: .radiusM))
				.overlay {
					RoundedRectangle(cornerRadius: .radiusM)
						.stroke(.gray, lineWidth: .cardBorderWidth)
				}
				.shadow(color: scheme.foregroundColor.opacity(.cardShadowOpacity), radius: .cardShadowRadius)
				.padding(horizontal: .spacingL)

				ScrollView(.horizontal) {
					HStack(spacing: .spacingM) {
						ForEach(store.breed.temperament.split(separator: String.temperamentSeparator), id: \.self) { temperament in
							Text(temperament)
								.padding(vertical: .spacingS, horizontal: .spacingM)
								.background(Color.brown)
								.clipShape(RoundedRectangle(cornerRadius: .radiusM))
						}
					}
					.padding(horizontal: .spacingL)
				}

				if let description = store.breed.description {
					VStack(alignment: .leading, spacing: .spacingS) {
						Text("About")
							.font(.headline)

						ExpandableTextView(
							text: description,
							lineLimit: .descriptionLineLimit,
							font: .callout,
							foregroundColor: scheme.foregroundColor,
							backgroundColor: scheme.backgroundColor,
							isExpanded: $subscriptionExpanded
						)
					}
					.padding(horizontal: .spacingL)
				}
			}
			.padding(bottom: .spacingXXL)
			.offset(y: .contentOverlapOffset)
		}
		.scrollIndicators(.hidden)
		.toolbar(.hidden, for: .tabBar)
		.toolbarBackground(.hidden, for: .navigationBar)
		.ignoresSafeArea()
	}

	@ViewBuilder
	private func heroCard(source: ImageSource) -> some View {
		switch source {
		case .loading:
			progressView

		case let .assets(name):
			Image(name)
				.resizable()
				.scaledToFill()
				.clipped()
				.clipShape(RoundedRectangle(cornerRadius: .radiusS))

		case let .local(_, data):
			Image(uiImage: UIImage(data: data) ?? UIImage())
				.resizable()
				.scaledToFill()
				.clipped()
				.clipShape(RoundedRectangle(cornerRadius: .radiusS))

		case let .remote(_, url):
			KFImage(URL(string: url))
				.placeholder { progressView }
				.loadDiskFileSynchronously()
				.cacheOriginalImage()
				.resizable()
				.scaledToFill()
				.clipped()
		}
	}

	private var progressView: some View {
		ProgressView()
			.frame(maxWidth: .infinity, maxHeight: .infinity)
			.aspectRatio(1, contentMode: .fit)
	}
}

private extension BreedDetailsView {
  func countryOriginValue(for breed: CatBreed) -> String? {
    guard let origin = breed.origin else { return nil }
    var value = origin

    if let flag = breed.flagEmoji {
      value += " \(flag)"
    }

    return value
  }
}

// MARK: - Constants
private extension CGFloat {
  static let cardBorderWidth: Self = 1
  static let cardShadowRadius: Self = 10
  static let contentOverlapOffset: Self = -40
  static let favoriteIconSize: Self = 24
}

private extension Double {
  static let cardShadowOpacity: Self = 0.3
}

private extension Int {
  static let descriptionLineLimit: Self = 5
}

private extension String {
  static let favoriteIcon: Self = "heart.fill"
  static let notFavoriteIcon: Self = "heart"
  static let temperamentSeparator: Self = ", "
}

// MARK: - Previews
#if DEBUG
#Preview {
  let mockBreed = CatBreed(
    id: "1",
    name: "Siamese",
    countryCode: "TH",
    origin: "Thailand",
    description: "Elegant and graceful, the Siamese cat is one of the oldest and most recognizable Asian breeds.",
    lifespan: "10 - 15",
    temperament: "Affectionate, Social, Intelligent, Playful, Active",
    isFavorite: true,
    referenceImageId: "1",
    image: .assets(.breed)
  )

  return BreedDetailsView(
    store: Store(initialState: BreedDetailsFeature.State(breed: mockBreed)) {
      BreedDetailsFeature()
    }
  )
}
#endif
