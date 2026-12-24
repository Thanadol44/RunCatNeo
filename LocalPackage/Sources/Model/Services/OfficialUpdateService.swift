import DataSource
import Foundation

struct OfficialUpdateService {
    private let urlSessionClient: URLSessionClient

    init(_ appDependencies: AppDependencies) {
        self.urlSessionClient = appDependencies.urlSessionClient
    }

    func countNewCommits() async throws -> Int {
        let (data, response) = try await urlSessionClient.data(OfficialRepository.comparisonURL)
        guard let response = response as? HTTPURLResponse, response.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(Comparison.self, from: data).newCommitCount
    }

    private struct Comparison: Decodable {
        var newCommitCount: Int

        enum CodingKeys: String, CodingKey {
            case newCommitCount = "ahead_by"
        }
    }
}
