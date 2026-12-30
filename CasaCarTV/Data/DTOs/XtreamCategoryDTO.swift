import Foundation

struct XtreamCategoryDTO: Codable, Sendable {
    let categoryID: FlexibleString
    let categoryName: FlexibleString

    enum CodingKeys: String, CodingKey {
        case categoryID = "category_id"
        case categoryName = "category_name"
    }
}
