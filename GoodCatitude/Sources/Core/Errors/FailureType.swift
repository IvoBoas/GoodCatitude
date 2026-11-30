//
//  FailureType.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 14/12/2024.
//

import Foundation

enum FailureType: Equatable {

	case error(message: String)
	case warning(message: String)

	var message: String {
		switch self {
		case .error(let message), .warning(let message):
			return message
		}
	}

}

extension FailureType {

	init(error: any Error) {
		switch error {
		case let error as HttpError:
			self = .error(message: error.failureMessage)

		case is CrudError:
			self = .warning(message: "Error saving data on device")

		default:
			self = .error(message: HttpError.unknown.failureMessage)
		}
	}

}

private extension HttpError {

	var failureMessage: String {
		switch self {
		case .networkUnavailable:
			return "No internet connection. Results shown may be outdated."

		case .invalidResponse:
			return "Received invalid data from the server. Results shown may be outdated."

		case .unknown:
			return "Failed to fetch cat breeds. Results shown may be outdated."
		}
	}

}
