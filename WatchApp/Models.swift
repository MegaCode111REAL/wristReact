import Foundation

struct SoundLibrary: Codable {
    let version: Int
    var name: String
    var pages: [SoundPage]
}

struct SoundPage: Codable, Identifiable {
    var id: String
    var name: String
    var sounds: [SoundItem]
}

struct SoundItem: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var audio: String
    var icon: String
}

struct MyInstantsResponse: Decodable {
    let count: Int?
    let next: URL?
    let results: [MyInstant]
}

struct MyInstant: Decodable, Identifiable {
    let name: String
    let slug: String
    let sound: URL
    let description: String?
    let tags: String?

    var id: String { slug }

    var sourceURL: URL {
        URL(string: "https://www.myinstants.com/en/instant/\(slug)/")!
    }
}

enum WristReactError: LocalizedError {
    case invalidRepository
    case invalidBranch
    case invalidManifest(String)
    case http(Int)
    case missingLocalFile
    case invalidAssetPath

    var errorDescription: String? {
        switch self {
        case .invalidRepository:
            return "Enter a repository as owner/name."
        case .invalidBranch:
            return "The branch name is invalid."
        case .invalidManifest(let reason):
            return "The sound library is invalid: \(reason)"
        case .http(let status):
            return "GitHub returned HTTP \(status). Check the repository, token and internet connection."
        case .missingLocalFile:
            return "This sound has not been downloaded yet. Sync your library first."
        case .invalidAssetPath:
            return "The library contains an unsafe file path."
        }
    }
}
