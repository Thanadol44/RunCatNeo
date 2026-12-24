import AllocatedUnfairLock
import Foundation
import Testing

@testable import DataSource
@testable import Model

struct StormbreakerTests {
    @Test
    func bundled_artwork_matches_frame_counts_of_both_kinds() throws {
        let url = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .appending(path: "../../../../RunCatNeo/Stormbreaker.plist")
            .standardizedFileURL
        let sut = StormbreakerFrames(propertyList: try Data(contentsOf: url))
        for kind in RunnerKind.allCases.filter(\.isStormbreaker) {
            #expect(sut.frames[kind]?.count == Runner(kind: kind).resourceNames().count)
        }
    }

    @Test
    func updateCPULoad_switches_between_blue_and_orange_artwork() throws {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        let blue = RunnerBundle(runner: Runner(kind: .stormbreaker), frames: [.custom(Data("blue".utf8))])
        let orange = RunnerBundle(runner: Runner(kind: .stormbreakerOrange), frames: [.custom(Data("orange".utf8))])
        let sut = RunnerService(
            .testDependencies(appStateClient: .testDependency(appState)),
            stormbreaker: StormbreakerFrames(frames: [
                .stormbreaker: [.custom(Data("blue".utf8))],
                .stormbreakerOrange: [.custom(Data("orange".utf8))],
            ])
        )
        try sut.update(runner: blue.runner)
        try sut.update(heavyLoadRunner: orange.runner)
        #expect(appState.withLock(\.runnerBundles.latestValue) == blue)
        sut.updateCPULoad(percent: 99)
        sut.updateCPULoad(percent: 99)
        #expect(appState.withLock(\.runnerBundles.latestValue) == orange)
        sut.updateCPULoad(percent: 10)
        sut.updateCPULoad(percent: 10)
        #expect(appState.withLock(\.runnerBundles.latestValue) == blue)
    }
}
