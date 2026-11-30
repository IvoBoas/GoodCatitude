//
//  ApiEndpoint.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 14/12/2024.
//

import Foundation

enum ApiEndpoint {
	private static let baseURL = "https://api.thecatapi.com/v1"

	case breeds(page: Int, limit: Int)
	case searchBreeds(query: String)
	case image(id: String)
	case breedImages(breedId: String, limit: Int)

	var url: String {
		switch self {
		case .breeds: "\(ApiEndpoint.baseURL)/breeds"
		case .searchBreeds: "\(ApiEndpoint.baseURL)/breeds/search"
		case let .image(id): "\(ApiEndpoint.baseURL)/images/\(id)"
		case .breedImages: "\(ApiEndpoint.baseURL)/images/search"
		}
	}

	var params: [String: Any]? {
		switch self {
		case let .breeds(page, limit):
			return [
				"page": page,
				"limit": limit
			]

		case let .searchBreeds(query):
			return [
				"q": query,
				"attach_image": 1
			]

		case let .breedImages(breedId, limit):
			return [
				"breed_ids": breedId,
				"limit": limit
			]

		case .image:
			return nil
		}
	}
}
