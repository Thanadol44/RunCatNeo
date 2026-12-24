import DataSource
import Foundation

struct StormbreakerFrames: Sendable {
    let frames: [StormbreakerLoad.Stage: [Frame]]

    // Load all six sequences once. Changing CPU bands never reads from disk.
    static let bundled: Self = {
        guard let url = Bundle.main.url(forResource: "Stormbreaker", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let assets = try? PropertyListDecoder().decode([String: [Data]].self, from: data) else {
            return Self(frames: [:])
        }
        var sequences = [StormbreakerLoad.Stage: [Frame]]()
        let count = Runner(kind: .stormbreaker).resourceNames().count
        for stage in StormbreakerLoad.Stage.allCases {
            guard let images = assets[stage.rawValue], images.count == count else {
                return Self(frames: [:])
            }
            sequences[stage] = images.map(Frame.custom)
        }
        return Self(frames: sequences)
    }()
}
