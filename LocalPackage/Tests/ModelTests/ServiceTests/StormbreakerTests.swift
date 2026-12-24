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
        #expect(sut.blueLevels.map(\.count) == Array(repeating: 18, count: CPULoad.levelCount))
    }

    @Test(arguments: [(0.0, 0), (14.9, 0), (15.0, 1), (36.0, 2), (45.0, 3), (60.0, 4)])
    func updateCPULoad_shows_the_blue_artwork_of_the_load_level(percent: Double, level: Int) throws {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        let levels = (0 ..< CPULoad.levelCount).map { [Frame.custom(Data([UInt8($0)]))] }
        let runner = Runner(kind: .stormbreaker)
        let sut = RunnerService(
            .testDependencies(appStateClient: .testDependency(appState)),
            stormbreaker: StormbreakerFrames(frames: [.stormbreaker: levels[0]], blueLevels: levels)
        )
        try sut.update(runner: runner)
        sut.updateCPULoad(percent: percent)
        #expect(appState.withLock(\.runnerBundles.latestValue) == RunnerBundle(runner: runner, frames: levels[level]))
    }

    @Test
    func updateCPULoad_switches_between_blue_and_gold_artwork() throws {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        let blue = RunnerBundle(runner: Runner(kind: .stormbreaker), frames: [.custom(Data("blue".utf8))])
        let gold = RunnerBundle(runner: Runner(kind: .stormbreakerGold), frames: [.custom(Data("gold".utf8))])
        let sut = RunnerService(
            .testDependencies(appStateClient: .testDependency(appState)),
            stormbreaker: StormbreakerFrames(frames: [
                .stormbreaker: [.custom(Data("blue".utf8))],
                .stormbreakerGold: [.custom(Data("gold".utf8))],
            ])
        )
        try sut.update(runner: blue.runner)
        try sut.update(heavyLoadRunner: gold.runner)
        #expect(appState.withLock(\.runnerBundles.latestValue) == blue)
        sut.updateCPULoad(percent: 99)
        sut.updateCPULoad(percent: 99)
        #expect(appState.withLock(\.runnerBundles.latestValue) == gold)
        sut.updateCPULoad(percent: 10)
        sut.updateCPULoad(percent: 10)
        #expect(appState.withLock(\.runnerBundles.latestValue) == blue)
    }

    @Test(arguments: [(true, 0.0, 0 ..< 6), (true, 36.0, 12 ..< 18), (true, 90.0, 24 ..< 30), (false, 45.0, 0 ..< 30)])
    func custom_runner_frames_are_split_by_load_level_when_enabled(isOn: Bool, percent: Double, expected: Range<Int>) {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        let runner = Runner(id: "custom", name: "Custom", isTemplate: false, frameOrder: .custom(Array(0 ..< 30)))
        let frames = (0 ..< 30).map { Frame.custom(Data([UInt8($0)])) }
        appState.withLock {
            $0.runnerSelections.send(RunnerSelection(normal: RunnerBundle(runner: runner, frames: frames)))
        }
        let sut = RunnerService(.testDependencies(
            appStateClient: .testDependency(appState),
            userDefaultsClient: testDependency(of: UserDefaultsClient.self) {
                $0.bool = { _ in isOn }
                $0.integer = { _ in 95 }
            }
        ))
        sut.updateCPULoad(percent: percent)
        sut.update(splitsFramesByLoadLevel: isOn)
        let expectedBundle = RunnerBundle(runner: runner, frames: Array(frames[expected]))
        #expect(appState.withLock(\.runnerBundles.latestValue) == expectedBundle)
    }
}
