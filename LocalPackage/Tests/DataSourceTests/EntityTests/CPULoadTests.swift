import Testing

@testable import DataSource

struct CPULoadTests {
    @Test(arguments: [
        (95, [(0, .normal), (94, .normal), (95, .normal), (94, .normal), (95, .normal), (nil, .normal), (95, .normal),
              (95, .heavy), (90, .heavy), (89.9, .heavy), (91, .heavy), (5, .heavy), (12, .normal)]),
        (50, [(49, .normal), (50, .normal), (50, .heavy), (45, .heavy), (45, .heavy), (44, .heavy), (44, .normal)]),
    ] as [(Int, [(Double?, CPULoad.Stage)])])
    func sample_switches_stage_after_two_consecutive_crossings(
        threshold: Int,
        samples: [(Double?, CPULoad.Stage)]
    ) {
        var sut = CPULoad()
        for (percent, expected) in samples {
            sut.sample(percent: percent, threshold: threshold)
            #expect(sut.stage == expected)
        }
    }
}
