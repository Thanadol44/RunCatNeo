/*
 StormbreakerFrames.swift
 Model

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

import DataSource
import Foundation

struct StormbreakerFrames: Sendable {
    let frames: [RunnerKind: [Frame]]

    static let bundled: Self = {
        guard let url = Bundle.main.url(forResource: "Stormbreaker", withExtension: "plist"),
              let data = try? Data(contentsOf: url) else {
            return Self(frames: [:])
        }
        return Self(propertyList: data)
    }()

    let blueLevels: [[Frame]]

    init(frames: [RunnerKind: [Frame]], blueLevels: [[Frame]] = []) {
        self.frames = frames
        self.blueLevels = blueLevels
    }

    init(propertyList data: Data) {
        let assets = (try? PropertyListDecoder().decode([String: [Data]].self, from: data)) ?? [:]
        let levels = (1 ... CPULoad.levelCount).compactMap { number in
            assets["blue\(number)"]?.map(Frame.custom)
        }
        var frames = [RunnerKind: [Frame]]()
        frames[.stormbreaker] = levels.first
        frames[.stormbreakerOrange] = assets["orange"]?.map(Frame.custom)
        self.init(frames: frames, blueLevels: levels.count == CPULoad.levelCount ? levels : [])
    }
}
