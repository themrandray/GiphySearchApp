import Foundation

struct GifResponse: Decodable {
    let data: [GifObject]
    let pagination: Pagination
}

struct GifObject: Decodable {
    let id: String
    let title: String
    let images: GifImages
}

struct GifImages: Decodable {
    let fixedWidth: GifImageInfo
    let original: GifImageInfo

    enum CodingKeys: String, CodingKey {
        case fixedWidth = "fixed_width"
        case original
    }
}

struct GifImageInfo: Decodable {
    let url: String
    let width: String
    let height: String
}

struct Pagination: Decodable {
    let totalCount: Int
    let count: Int
    let offset: Int

    enum CodingKeys: String, CodingKey {
        case totalCount = "total_count"
        case count
        case offset
    }
}
