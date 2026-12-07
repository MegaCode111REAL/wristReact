import Foundation

enum GitHubClient {
    static func validate(owner: String, repository: String, branch: String) throws {
        let ownerPattern = #"^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37})$"#
        let repoPattern = #"^[A-Za-z0-9_.-]{1,100}$"#
        let branchPattern = #"^[A-Za-z0-9._/-]{1,120}$"#

        guard owner.range(of: ownerPattern, options: .regularExpression) != nil,
              repository.range(of: repoPattern, options: .regularExpression) != nil else {
            throw WristReactError.invalidRepository
        }
        guard branch.range(of: branchPattern, options: .regularExpression) != nil,
              !branch.split(separator: "/").contains("..") else {
            throw WristReactError.invalidBranch
        }
    }

    static func fetchManifest(owner: String, repository: String, branch: String, token: String) async throws -> Data {
        try validate(owner: owner, repository: repository, branch: branch)
        let path = "https://raw.githubusercontent.com/\(owner)/\(repository)/\(branch)/sounds.json"
        guard let url = URL(string: path) else { throw WristReactError.invalidRepository }

        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue("wristReact-watchOS", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw WristReactError.http(-1) }
        guard (200...299).contains(http.statusCode) else { throw WristReactError.http(http.statusCode) }
        return data
    }

    static func downloadAsset(path: String, owner: String, repository: String, branch: String, token: String) async throws -> Data {
        guard isSafeAssetPath(path) else { throw WristReactError.invalidAssetPath }
        try validate(owner: owner, repository: repository, branch: branch)

        let encodedPath = path.split(separator: "/").map {
            String($0).addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? String($0)
        }.joined(separator: "/")
        let urlString = "https://raw.githubusercontent.com/\(owner)/\(repository)/\(branch)/\(encodedPath)"
        guard let url = URL(string: urlString) else { throw WristReactError.invalidAssetPath }

        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.setValue("wristReact-watchOS", forHTTPHeaderField: "User-Agent")
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw WristReactError.http(-1) }
        guard (200...299).contains(http.statusCode) else { throw WristReactError.http(http.statusCode) }
        return data
    }

    static func isSafeAssetPath(_ path: String) -> Bool {
        guard !path.isEmpty,
              !path.hasPrefix("/"),
              !path.contains("\\"),
              !path.contains(":") else { return false }
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        return !parts.isEmpty && parts.allSatisfy { !$0.isEmpty && $0 != "." && $0 != ".." }
    }
}
