// CPU bands for the personal Stormbreaker runner, independent of animation speed.
public struct StormbreakerLoad: Sendable {
    public enum Stage: String, Sendable, CaseIterable {
        case blue, gold

        public var frameCount: Int {
            switch self {
            case .blue: 18
            case .gold: 12
            }
        }
    }

    public private(set) var stage: Stage = .blue
    private var pendingTransition = false

    public init() {}

    public mutating func sample(percent: Double?) {
        guard let percent, percent.isFinite else {
            pendingTransition = false
            return
        }
        // Require two consecutive samples on either side of the gold thresholds.
        let crossing = stage == .gold ? percent < 90 : percent >= 95
        guard crossing && pendingTransition else {
            pendingTransition = crossing
            return
        }
        pendingTransition = false
        stage = stage == .gold ? .blue : .gold
    }
}
