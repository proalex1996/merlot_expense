import Foundation

struct AppConfiguration {
    let environment: String
    let apiBaseURL: URL

    static let current = AppConfiguration(bundle: .main)

    init(bundle: Bundle) {
        guard
            let environment = bundle.object(forInfoDictionaryKey: "APP_ENVIRONMENT") as? String,
            let baseURLString = bundle.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
            let apiBaseURL = URL(string: baseURLString),
            apiBaseURL.scheme != nil,
            apiBaseURL.host != nil
        else {
            preconditionFailure("App environment configuration is missing or invalid")
        }

        self.environment = environment
        self.apiBaseURL = apiBaseURL
    }
}
