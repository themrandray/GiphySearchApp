import XCTest
@testable import GiphySearchApp

/// Unit tests for endpoint building, error messages, and GIF response decoding
final class GiphySearchAppTests: XCTestCase {

    func testSearchEndpointBuildsValidURL() throws {
        let url = GiphyEndpoint.search(query: "cats", limit: 25, offset: 50).url

        XCTAssertNotNil(url)

        let urlString = try XCTUnwrap(url?.absoluteString)
        XCTAssertTrue(urlString.contains("api_key="))
        XCTAssertTrue(urlString.contains("q=cats"))
        XCTAssertTrue(urlString.contains("limit=25"))
        XCTAssertTrue(urlString.contains("offset=50"))
    }

    func testNetworkErrorProvidesReadableMessage() {
        let error = NetworkError.serverError(500)
        XCTAssertEqual(error.localizedDescription, "Server error (500). Please try again later.")
    }

    func testNetworkError429ProvidesReadableMessage() {
        let error = NetworkError.serverError(429)
        XCTAssertEqual(error.localizedDescription, "Too many requests. Please wait a moment and try again.")
    }

    @MainActor
    func testGifResponseDecoding() throws {
        let json = """
        {
          "data": [
            {
              "id": "abc123",
              "title": "Funny Cat",
              "images": {
                "fixed_width": {
                  "url": "https://example.com/fixed.gif",
                  "width": "200",
                  "height": "200"
                },
                "original": {
                  "url": "https://example.com/original.gif",
                  "width": "400",
                  "height": "400"
                }
              }
            }
          ],
          "pagination": {
            "total_count": 1,
            "count": 1,
            "offset": 0
          }
        }
        """

        let data = try XCTUnwrap(json.data(using: .utf8))
        let decoded = try JSONDecoder().decode(GifResponse.self, from: data)

        XCTAssertEqual(decoded.data.count, 1)
        XCTAssertEqual(decoded.data.first?.id, "abc123")
        XCTAssertEqual(decoded.data.first?.title, "Funny Cat")
        XCTAssertEqual(decoded.pagination.totalCount, 1)
    }
}
