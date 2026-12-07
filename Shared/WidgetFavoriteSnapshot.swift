import Foundation

struct WidgetFavoriteSnapshot: Codable, Identifiable, Hashable {
    let slot: Int
    let id: String
    let name: String
    let audio: String
    let iconFilename: String
    let pageID: String
    let pageName: String

    var deepLink: URL {
        URL(string: "wristreact://favorite/\(slot)")!
    }
}
