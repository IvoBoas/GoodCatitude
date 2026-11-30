//
//  AccessibilityIdentifier.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 30/11/2026.
//

import Foundation

enum AccessibilityIdentifier: Hashable {
	case breedCard(BreedCard)
	case breedDetails(BreedDetails)

	enum BreedCard: Hashable {
		case container(id: String)
		case favoriteButton(id: String)

		var value: String {
			switch self {
			case let .container(id): id
			case let .favoriteButton(id): "\(id).favorite_button"
			}
		}
	}

	enum BreedDetails: Hashable {
		case name
		case favoriteButton
		case photo

		var value: String {
			switch self {
			case .name: "name"
			case .favoriteButton: "favorite_button"
			case .photo: "photo"
			}
		}
	}

	var value: String {
		switch self {
		case let .breedCard(id): "breed_card.\(id.value)"
		case let .breedDetails(id): "breed_details.\(id.value)"
		}
	}
}
