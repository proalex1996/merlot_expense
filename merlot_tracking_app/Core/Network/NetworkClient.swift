//
//  NetworkClient.swift
//  merlot_tracking_app
//

import Combine
import Foundation

enum NetworkHTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

struct NetworkRequest {
    let path: String
    let method: NetworkHTTPMethod
    let headers: [String: String]
    let body: Data?

    init(
        path: String,
        method: NetworkHTTPMethod = .get,
        headers: [String: String] = [:],
        body: Data? = nil
    ) {
        self.path = path
        self.method = method
        self.headers = headers
        self.body = body
    }
}

protocol NetworkClient {
    func request<Response: Decodable>(
        _ request: NetworkRequest,
        decoding responseType: Response.Type
    ) -> AnyPublisher<Response, Error>
}
