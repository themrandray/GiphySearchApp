import Foundation

/// Performs requests to the Giphy API and decodes GIF search results
final class GiphyAPIClient {
    private let decoder = JSONDecoder()

    /// Fetches a page of GIFs for the given search query
    func fetchGIFs(query: String, limit: Int, offset: Int) async throws -> GifResponse {
        guard let url = GiphyEndpoint.search(query: query, limit: limit, offset: offset).url else {
            throw NetworkError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        // Non-2xx responses are converted into a readable app-specific network error
        guard 200...299 ~= httpResponse.statusCode else {
            throw NetworkError.serverError(httpResponse.statusCode)
        }

        do {
            return try decoder.decode(GifResponse.self, from: data)
        } catch {
            throw NetworkError.decodingError
        }
    }
}
