//
//  MoyaNetworkClient.swift
//  merlot_tracking_app
//

import Combine
import CombineMoya
import Foundation
import Alamofire
import Moya

final class MoyaNetworkClient: NetworkClient {
    private let provider: MoyaProvider<MultiTarget>
    private let baseURL: URL

    init(
        baseURL: URL = AppConfiguration.current.apiBaseURL,
        provider: MoyaProvider<MultiTarget> = MoyaProvider<MultiTarget>()
    ) {
        self.baseURL = baseURL
        self.provider = provider
    }

    func request<Response: Decodable>(
        _ request: NetworkRequest,
        decoding responseType: Response.Type
    ) -> AnyPublisher<Response, Error> {
        provider
            .requestPublisher(MultiTarget(MoyaRequestTarget(baseURL: baseURL, request: request)))
            .filterSuccessfulStatusCodes()
            .map(responseType)
            .mapError { $0 as Error }
            .eraseToAnyPublisher()
    }
}

private struct MoyaRequestTarget: TargetType {
    let baseURL: URL
    let request: NetworkRequest

    var path: String { request.path }
    var method: Moya.Method {
        Moya.Method(rawValue: request.method.rawValue)
    }
    var task: Task {
        if let body = request.body {
            return .requestData(body)
        }
        return .requestPlain
    }
    var headers: [String: String]? { request.headers.isEmpty ? nil : request.headers }
    var sampleData: Data { Data() }
}
