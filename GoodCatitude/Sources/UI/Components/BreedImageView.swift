//
//  BreedImageView.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import ComposableArchitecture
import SwiftUI

struct BreedImageView<Placeholder: View>: View {
	@Dependency(\.imageLoader) private var imageLoader
	@Environment(\.displayScale) private var displayScale
	@State private var loaded: (imageId: String, image: UIImage)?

	let imageId: String?
	let pointSize: CGFloat
	let contentMode: ContentMode
	let placeholder: Placeholder

	init(
		imageId: String?,
		pointSize: CGFloat,
		contentMode: ContentMode = .fill,
		@ViewBuilder placeholder: () -> Placeholder
	) {
		self.imageId = imageId
		self.pointSize = pointSize
		self.contentMode = contentMode
		self.placeholder = placeholder()
	}

	var body: some View {
		content
			.task(id: imageId) { await loadImage() }
			.animation(.contentTransition, value: loaded?.imageId)
	}

	@ViewBuilder
	private var content: some View {
		if imageId == nil {
			Image(.defaultBreedAvatar)
				.resizable()
				.aspectRatio(contentMode: contentMode)
				.transition(.opacity)
		} else if let image {
			Image(uiImage: image)
				.resizable()
				.aspectRatio(contentMode: contentMode)
				.transition(.opacity)
		} else {
			placeholder
				.transition(.opacity)
		}
	}
}

// MARK: Helpers
private extension BreedImageView {
	var maxPixelSize: CGFloat {
		pointSize * displayScale
	}

	var image: UIImage? {
		guard let imageId else { return nil }

		if let loaded, loaded.imageId == imageId {
			return loaded.image
		}

		return imageLoader.cachedImage(imageId, maxPixelSize)
	}

	func loadImage() async {
		guard let imageId, image == nil else { return }
		guard let image = try? await imageLoader.loadImage(imageId, maxPixelSize) else { return }

		loaded = (imageId, image)
	}
}

// MARK: - Constants
private extension Animation {
	static let contentTransition: Self = .easeOut(duration: 0.25)
}

// MARK: - Preview
#if DEBUG
#Preview {
	BreedImageView(imageId: "1", pointSize: 200) {
		Color.gray
	}
	.frame(width: 200, height: 200)
	.clipShape(.circle)
}
#endif
