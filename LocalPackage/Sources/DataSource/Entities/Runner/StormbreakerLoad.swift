// CPU bands for the personal Stormbreaker runner, independent of animation speed.
public struct StormbreakerLoad: Sendable {
    public enum Stage: String, Sendable, CaseIterable {
        case blue1, blue2, blue3, blue4, blue5, gold
    }

    public private(set) var stage: Stage = .blue1
    private var pendingTransition = false

    public init() {}

    public mutating func sample(percent: Double?) {
        guard let percent, percent.isFinite else {
            pendingTransition = false
            return
        }
        // Require two consecutive samples on either side of the gold thresholds.
        let crossing = stage == .gold ? percent < 90 : percent >= 95
        if crossing && pendingTransition {
            pendingTransition = false
            if stage != .gold {
                stage = .gold
                return
            }
        } else {
            pendingTransition = crossing
            if stage == .gold { return }
        }
        stage = switch percent {
        case ..<20: .blue1
        case ..<40: .blue2
        case ..<60: .blue3
        case ..<80: .blue4
        default: .blue5
        }
    }
}
