//
//  HttpClient.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import Foundation

@DependencyClient
struct HttpClient: Sendable {
	var data: @Sendable (_ request: URLRequest) async throws -> Data
}

extension HttpClient {
	func get<T: Decodable>(_ endpoint: ApiEndpoint) async throws -> T {
		@Dependency(\.logService) var logService

		let request = try makeRequest(for: endpoint)
		let data = try await self.data(request)

		do {
			return try JSONDecoder().decode(T.self, from: data)
		} catch {
			logService.error("Failed to decode response for \(endpoint)", error: error, category: .network)

			throw HttpError.invalidResponse
		}
	}

	func getData(from url: String) async throws -> Data {
		guard let url = URL(string: url) else { throw HttpError.unknown }
		let request = URLRequest(url: url)
		return try await self.data(request)
	}

	private func makeRequest(for endpoint: ApiEndpoint) throws -> URLRequest {
		guard var components = URLComponents(string: endpoint.url) else {
			throw HttpError.unknown
		}

		if let params = endpoint.params, !params.isEmpty {
			components.queryItems = params
				.sorted { $0.key < $1.key }
				.map { URLQueryItem(name: $0.key, value: "\($0.value)") }
		}

		guard let url = components.url else {
			throw HttpError.unknown
		}

		var request = URLRequest(url: url)

		if let apiKey = Secrets.apiKey {
			request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
		}

		return request
	}
}

extension DependencyValues {
	var httpClient: HttpClient {
		get { self[HttpClient.self] }
		set { self[HttpClient.self] = newValue }
	}
}

// MARK: Live
extension HttpClient: DependencyKey {
	static let liveValue = Self(
		data: { request in
			@Dependency(\.logService) var logService

			do {
				let (data, response) = try await URLSession.shared.data(for: request)

				guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
					throw HttpError.invalidResponse
				}

				return data
			} catch {
				logService.error(
					"Request to \(request.url?.absoluteString ?? "unknown URL") failed",
					error: error,
					category: .network
				)

				throw HttpError.from(error)
			}
		}
	)

	static let testValue = Self()
}
