import AllocatedUnfairLock
import Foundation
import Testing

@testable import DataSource
@testable import Model

struct StormbreakerTests {
    @Test
    func thresholdsHoldGoldAcrossBriefDipsAndMissingSamples() {
        var load = StormbreakerLoad()
        let samples: [(Double?, StormbreakerLoad.Stage)] = [
            (0, .blue1), (19.9, .blue1), (20, .blue2), (40, .blue3),
            (60, .blue4), (80, .blue5), (95, .blue5), (94, .blue5),
            (100, .blue5), (nil, .blue5), (95, .blue5), (95, .gold),
            (90, .gold), (89.9, .gold), (91, .gold), (5, .gold), (12, .blue1)
        ]
        for (percent, expected) in samples {
            load.sample(percent: percent)
            #expect(load.stage == expected)
        }
    }

    @Test
    func changingLoadOnlyAffectsTheSelectedStormbreaker() throws {
        let state = AllocatedUnfairLock<AppState>(initialState: .init())
        let deps = AppDependencies.testDependencies(appStateClient: .testDependency(state))
        let frames = Dictionary(uniqueKeysWithValues: StormbreakerLoad.Stage.allCases.map { stage in
            (stage, [Frame.custom(Data(stage.rawValue.utf8))])
        })
        let service = RunnerService(deps, stormbreaker: StormbreakerFrames(frames: frames))
        let axe = Runner(kind: .stormbreaker)
        #expect(!axe.isTemplate)
        #expect(axe.resourceNames().count == 18)
        try service.update(runner: axe)
        service.updateStormbreaker(cpuPercent: 50)
        #expect(state.withLock(\.runnerBundles.latestValue) == RunnerBundle(runner: axe, frames: frames[.blue3]!))
        service.updateStormbreaker(cpuPercent: 98)
        service.updateStormbreaker(cpuPercent: 99)
        #expect(state.withLock(\.runnerBundles.latestValue) == RunnerBundle(runner: axe, frames: frames[.gold]!))
        try service.update(runner: .default)
        service.updateStormbreaker(cpuPercent: 25)
        service.updateStormbreaker(cpuPercent: 35)
        #expect(state.withLock(\.runnerBundles.latestValue)?.runner == .default)
        try service.update(runner: axe)
        #expect(state.withLock(\.runnerBundles.latestValue) == RunnerBundle(runner: axe, frames: frames[.blue2]!))
    }
}
