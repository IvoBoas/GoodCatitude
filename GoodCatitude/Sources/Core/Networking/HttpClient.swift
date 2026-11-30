//
//  HttpClient.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import Alamofire
import ComposableArchitecture
import Foundation

final class HttpClient {
  static let apiKey = Secrets.apiKey

  static func request<T: Decodable>(
    endpoint: ApiEndpoint,
    method: HTTPMethod,
    headers: [String: String]
  ) async -> HttpRequestResult<T> {
    @Dependency(\.logService) var logService

    var encoding: ParameterEncoding

    switch method {
    case .post:
      encoding = JSONEncoding.default
    case .get:
      encoding = URLEncoding.default
    default:
      encoding = JSONEncoding.default
    }

    var newHeaders = headers

    if let apiKey {
      newHeaders["x-api-key"] = apiKey
    }

    return await withCheckedContinuation { continuation in
      AF.request(
        endpoint.url,
        method: method,
        parameters: endpoint.params,
        encoding: encoding,
        headers: HTTPHeaders(newHeaders)
      ).responseDecodable(of: T.self) { response in
        switch response.result {
        case let .success(data):
          continuation.resume(returning: .success(data))

        case let .failure(error):
          logService.error("Request \(endpoint) failed", error: error, category: .network)

          continuation.resume(returning: .error(.from(error)))
        }
      }
    }
  }

  static func getRequest<T: Decodable>(
    endpoint: ApiEndpoint,
    headers: [String: String] = [:]
  ) async -> HttpRequestResult<T> {
    return await request(
      endpoint: endpoint,
      method: .get,
      headers: headers
    )
  }

  static func getDataRequest(
    from url: String
  ) async -> HttpRequestResult<Data> {
    @Dependency(\.logService) var logService

    return await withCheckedContinuation { continuation in
      AF.request(
        url,
        method: .get
      )
      .responseData { response in
        switch response.result {
        case .success(let data):
          continuation.resume(returning: .success(data))
        case .failure(let error):
          logService.error("Data request to \(url) failed", error: error, category: .network)

          continuation.resume(returning: .error(.from(error)))
        }
      }
    }
  }
}
