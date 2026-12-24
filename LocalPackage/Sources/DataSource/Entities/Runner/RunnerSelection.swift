/*
 RunnerSelection.swift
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

public struct RunnerSelection: Sendable, Equatable {
    public var normal: RunnerBundle
    public var heavyLoad: RunnerBundle?

    public init(normal: RunnerBundle, heavyLoad: RunnerBundle? = nil) {
        self.normal = normal
        self.heavyLoad = heavyLoad
    }

    public func contains(runnerID: Runner.ID) -> Bool {
        normal.id == runnerID || heavyLoad?.id == runnerID
    }

    public func runnerBundle(for stage: CPULoad.Stage) -> RunnerBundle {
        switch stage {
        case .normal: normal
        case .heavy: heavyLoad ?? normal
        }
    }
}
