//
//  FlowLayout.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import SwiftUI

struct FlowLayout: Layout {
	var horizontalSpacing: CGFloat
	var verticalSpacing: CGFloat

	init(horizontalSpacing: CGFloat, verticalSpacing: CGFloat) {
		self.horizontalSpacing = horizontalSpacing
		self.verticalSpacing = verticalSpacing
	}

	init(spacing: CGFloat) {
		self.init(horizontalSpacing: spacing, verticalSpacing: spacing)
	}

	func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
		let rows = rows(maxWidth: proposal.width ?? .infinity, subviews: subviews)
		let width = rows.map(\.width).max() ?? 0
		let height = rows.map(\.height).reduce(0, +) + verticalSpacing * CGFloat(max(rows.count - 1, 0))

		return CGSize(width: width, height: height)
	}

	func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
		var y = bounds.minY

		for row in rows(maxWidth: bounds.width, subviews: subviews) {
			var x = bounds.minX

			for index in row.indices {
				let size = subviews[index].sizeThatFits(.unspecified)
				subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
				x += size.width + horizontalSpacing
			}

			y += row.height + verticalSpacing
		}
	}
}

// MARK: - Rows
private extension FlowLayout {
	struct Row {
		var indices: [Int] = []
		var width: CGFloat = 0
		var height: CGFloat = 0
	}

	func rows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
		var rows: [Row] = []
		var current = Row()

		for index in subviews.indices {
			let size = subviews[index].sizeThatFits(.unspecified)
			let proposedWidth = current.indices.isEmpty ? size.width : current.width + horizontalSpacing + size.width

			if proposedWidth > maxWidth, !current.indices.isEmpty {
				rows.append(current)
				current = Row()
			}

			current.width += (current.indices.isEmpty ? 0 : horizontalSpacing) + size.width
			current.height = max(current.height, size.height)
			current.indices.append(index)
		}

		if !current.indices.isEmpty {
			rows.append(current)
		}

		return rows
	}
}
