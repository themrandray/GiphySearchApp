import Foundation

enum NetworkError: Error {
    case invalidURL
    case invalidResponse
    case decodingError
    case serverError(Int)
    case unknown
}

extension NetworkError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid request. Please try again."
        case .invalidResponse:
            return "Invalid server response."
        case .decodingError:
            return "Failed to process data from server."
        case .serverError(let code):
            if code == 429 {
                return "Too many requests. Please wait a moment and try again."
            }
            return "Server error (\(code)). Please try again later."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }
}
