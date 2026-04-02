import Foundation

enum GiphyEndpoint {
    case search(query: String, limit: Int, offset: Int)

    var url: URL? {
        switch self {
        case .search(let query, let limit, let offset):
            var components = URLComponents(string: "\(Constants.baseURL)/search")
            components?.queryItems = [
                URLQueryItem(name: "api_key", value: Constants.giphyAPIKey),
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "offset", value: String(offset)),
                URLQueryItem(name: "rating", value: "g"),
                URLQueryItem(name: "lang", value: "en")
            ]
            return components?.url
        }
    }
}
