//
//  CatBreedEntryView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 16/12/2024.
//

import SwiftUI
import Kingfisher

struct CatBreedEntryView: View {

  @Environment(\.colorScheme) var scheme

  let breed: CatBreed
  let showLifespan: Bool

  var body: some View {
    CatBreedEntryImage(source: breed.image)
      .scaledToFill()
      .frame(width: .entryImageWidth)
      .clipped()
      .overlay {
        ZStack(alignment: .bottomLeading) {
          LinearGradient(
            gradient: Gradient(colors: [.clear, .black.opacity(.entryGradientOpacity)]),
            startPoint: .center,
            endPoint: .bottom
          )

          makeOverlay()
            .padding(.horizontal, ThemeLayout.spacingXS)
            .padding(.bottom, ThemeLayout.spacingS)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: .entryCornerRadius))
  }

  @ViewBuilder
  private func makeOverlay() -> some View {
    if showLifespan {
      VStack(alignment: .leading, spacing: ThemeLayout.spacingXXS) {
        Text(breed.name)
          .font(.caption2.bold())
          .lineLimit(.entryNameLineLimit)
          .multilineTextAlignment(.leading)
          .foregroundStyle(.white)

        Text("\(breed.lifespan) years")
          .font(.caption2.bold())
          .multilineTextAlignment(.leading)
          .foregroundStyle(.gray)
      }
    } else {
      Text(breed.name)
        .font(.caption2.bold())
        .lineLimit(.entryNameLineLimit)
        .multilineTextAlignment(.leading)
        .foregroundStyle(.white)
    }
  }

}

struct CatBreedEntryImage: View {

  let source: ImageSource

  var body: some View {
    switch source {
    case .loading:
      makeProgressView()

    case .assets(let name):
      Image(name)
        .resizable()

    case .local(_, let data):
      if let image = UIImage(data: data) {
        Image(uiImage: image)
          .resizable()
      }

    case .remote(_, let url):
      KFImage(URL(string: url))
        .placeholder { makeProgressView() }
        .cacheOriginalImage()
        .resizable()
    }
  }

  @ViewBuilder
  private func makeProgressView() -> some View {
    ProgressView()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .aspectRatio(1, contentMode: .fit)
  }

}

// MARK: - Constants

private extension CGFloat {
  static let entryImageWidth: Self = 100
  static let entryCornerRadius: Self = 8
}

private extension Double {
  static let entryGradientOpacity: Self = 0.8
}

private extension Int {
  static let entryNameLineLimit: Self = 2
}

#if DEBUG
#Preview {
  CatBreedEntryView(
    breed: CatBreed(
      id: "1",
      name: "Abyssinian",
      countryCode: nil,
      origin: nil,
      description: nil,
      lifespan: "15",
      temperament: "",
      isFavourite: true,
      referenceImageId: "1",
      image: .assets(.breed)
    ),
    showLifespan: false
  )
}
#endif
