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

  @State var offset: CGPoint = .zero
  @State var subscriptionExpanded: Bool = false

  var body: some View {
    PositionObservingScrollView(offset: $offset) {
      makeImageView(source: store.breed.image)
        .clipShape(RoundedRectangle(cornerRadius: .headerImageCornerRadius))
        .offset(y: -max(offset.y, 0))

      VStack(spacing: ThemeLayout.spacingM) {
        HStack(spacing: 0) {
          VStack(alignment: .leading, spacing: ThemeLayout.spacingXS) {
            Text(store.breed.name)
              .font(.title3)
              .foregroundStyle(.black)

            if let origin = countryOriginValue(
              origin: store.breed.origin,
              countryCode: store.breed.countryCode
            ) {
              Text("Origin: \(origin)")
                .font(.footnote)
                .foregroundStyle(.black)
            }

            Text("Lifespan: \(store.breed.lifespan) years")
              .font(.footnote)
              .foregroundStyle(.black)
          }

          Spacer()

          Button { send(.favouriteTapped) } label: {
            Image(systemName: store.breed.isFavourite ? .favouriteIcon : .notFavouriteIcon)
              .resizable()
              .scaledToFit()
              .frame(width: .favouriteIconSize, height: .favouriteIconSize)
              .foregroundStyle(.red)
          }
        }
        .frame(maxWidth: .infinity)
        .padding(vertical: ThemeLayout.spacingS)
        .padding(horizontal: ThemeLayout.spacingM)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: .cardCornerRadius))
        .overlay {
          RoundedRectangle(cornerRadius: .cardCornerRadius)
            .stroke(.gray, lineWidth: .cardBorderWidth)
        }
        .shadow(color: scheme.foregroundColor.opacity(.cardShadowOpacity), radius: .cardShadowRadius)
        .padding(horizontal: ThemeLayout.spacingL)

        ScrollView(.horizontal) {
          HStack(spacing: ThemeLayout.spacingM) {
            ForEach(store.breed.temperament.split(separator: String.temperamentSeparator), id: \.self) { temperament in
              Text(temperament)
                .padding(vertical: ThemeLayout.spacingS, horizontal: ThemeLayout.spacingM)
                .background(Color.brown)
                .clipShape(RoundedRectangle(cornerRadius: .cardCornerRadius))
            }
          }
          .padding(horizontal: ThemeLayout.spacingL)
        }

        if let description = store.breed.description {
          VStack(alignment: .leading, spacing: ThemeLayout.spacingS) {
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
          .padding(horizontal: ThemeLayout.spacingL)
        }
      }
      .padding(bottom: ThemeLayout.spacingXXL)
      .offset(y: .contentOverlapOffset)
    }
    .scrollIndicators(.hidden)
    .toolbar(.hidden, for: .tabBar)
    .toolbarBackground(.hidden, for: .navigationBar)
    .ignoresSafeArea()
  }

  @MainActor @ViewBuilder
  func makeImageView(source: ImageSource) -> some View {
    switch source {
    case .loading:
      makeProgressView()

    case .assets(let name):
      Image(name)
        .resizable()
        .scaledToFill()
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: .imageCornerRadius))

    case .local(_, let data):
      Image(uiImage: UIImage(data: data) ?? UIImage())
        .resizable()
        .scaledToFill()
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: .imageCornerRadius))

    case .remote(_, let url):
      KFImage(URL(string: url))
        .placeholder { makeProgressView() }
        .loadDiskFileSynchronously()
        .cacheOriginalImage()
        .resizable()
        .scaledToFill()
        .clipped()
    }
  }

  @ViewBuilder
  private func makeProgressView() -> some View {
    ProgressView()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .aspectRatio(1, contentMode: .fit)
  }

  private func countryOriginValue(
    origin: String?,
    countryCode: String?
  ) -> String? {
    guard let origin else {
      return nil
    }

    var value = origin

    if let flag = flagEmoji(countryCode) {
      value += " \(flag)"
    }

    return value
  }

  private func flagEmoji(_ countryCode: String?) -> String? {
    guard let countryCode else {
      return nil
    }

    var emoji = ""

    for scalar in countryCode.uppercased().unicodeScalars {
      if let flagScalar = UnicodeScalar(scalar.value + .flagScalarBase) {
        emoji.append(String(flagScalar))
      }
    }

    if emoji.isEmpty {
      return nil
    } else {
      return emoji
    }
  }

}

// MARK: - Constants
private extension CGFloat {
  static let headerImageCornerRadius: Self = 24
  static let cardCornerRadius: Self = 12
  static let imageCornerRadius: Self = 8
  static let cardBorderWidth: Self = 1
  static let cardShadowRadius: Self = 10
  static let contentOverlapOffset: Self = -40
  static let favouriteIconSize: Self = 24
}

private extension Double {
  static let cardShadowOpacity: Self = 0.3
}

private extension Int {
  static let descriptionLineLimit: Self = 5
}

private extension UInt32 {
  static let flagScalarBase: Self = 127397
}

private extension String {
  static let favouriteIcon: Self = "heart.fill"
  static let notFavouriteIcon: Self = "heart"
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
    isFavourite: true,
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
