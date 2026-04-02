import Foundation

enum Constants {
    static let giphyAPIKey = Bundle.main.object(forInfoDictionaryKey: "GIPHY_API_KEY") as? String ?? ""
    static let baseURL = "https://api.giphy.com/v1/gifs"
    static let defaultSearchDelay: TimeInterval = 0.8
    static let pageLimit = 25
}
