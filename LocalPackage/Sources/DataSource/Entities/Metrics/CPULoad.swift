/*
 CPULoad.swift
 DataSource

 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

 http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
 */

public struct CPULoad: Sendable {
    public static let selectableThresholds = Array(stride(from: 30, through: 95, by: 5))
    public static let defaultThreshold = 95
    public static let levelCount = levelLowerBounds.count + 1
    // Narrow at the low end because everyday CPU load rarely goes high.
    private static let levelLowerBounds = [15.0, 30.0, 45.0, 60.0]
    private static let recoveryMargin = 5

    public private(set) var stage = Stage.normal
    public private(set) var level = 0
    private var pendingTransition = false

    public init() {}

    // Requires two consecutive samples past a threshold so that brief spikes and dips do not switch runners.
    public mutating func sample(percent: Double?, threshold: Int) {
        guard let percent, percent.isFinite else {
            pendingTransition = false
            return
        }
        level = Self.levelLowerBounds.count { percent >= $0 }
        let crossing = switch stage {
        case .normal: percent >= Double(threshold)
        case .heavy: percent < Double(threshold - Self.recoveryMargin)
        }
        guard crossing, pendingTransition else {
            pendingTransition = crossing
            return
        }
        pendingTransition = false
        stage = switch stage {
        case .normal: .heavy
        case .heavy: .normal
        }
    }

    public enum Stage: Sendable {
        case normal
        case heavy
    }
}
