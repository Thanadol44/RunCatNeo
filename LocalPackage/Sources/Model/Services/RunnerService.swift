/*
 RunnerService.swift
 Model

 Created by Takuto Nakamura on 2026/05/07.
 Copyright 2026 Kyome22 (Takuto Nakamura)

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
import ImageIO
import SystemInfoKit

struct RunnerService {
    private let appStateClient: AppStateClient
    private let uuidClient: UUIDClient
    private let applicationSupportRepository: ApplicationSupportRepository
    private let userDefaultsRepository: UserDefaultsRepository
    private let stormbreaker: StormbreakerFrames

    init(_ appDependencies: AppDependencies, stormbreaker: StormbreakerFrames = .bundled) {
        self.stormbreaker = stormbreaker
        appStateClient = appDependencies.appStateClient
        uuidClient = appDependencies.uuidClient
        applicationSupportRepository = .init(appDependencies.dataClient, appDependencies.fileManagerClient)
        userDefaultsRepository = .init(appDependencies.userDefaultsClient)
    }

    private func prepareFrame(of runner: Runner, with name: String) throws -> Frame {
        if runner.isCustom {
            if let data = applicationSupportRepository.loadData(directory: runner.id, fileName: name, fileType: .png) {
                Frame.custom(data)
            } else {
                throw RCNError.customRunner(.loadingFailed)
            }
        } else {
            Frame.preset(name)
        }
    }

    private func prepareRunnerBundle(of runner: Runner) throws -> RunnerBundle {
        if case let .builtIn(kind) = runner.source, kind.isStormbreaker {
            guard let frames = stormbreaker.frames[kind] else {
                throw RCNError.customRunner(.loadingFailed)
            }
            return RunnerBundle(runner: runner, frames: frames)
        }
        let frames = try runner.resourceNames().map {
            try prepareFrame(of: runner, with: $0)
        }
        return RunnerBundle(runner: runner, frames: frames)
    }

    func update(runner: Runner) throws {
        let runnerBundle = try prepareRunnerBundle(of: runner)
        userDefaultsRepository.runnerID = runner.id
        appStateClient.withLock { state in
            var selection = state.runnerSelections.latestValue ?? RunnerSelection(normal: runnerBundle)
            selection.normal = runnerBundle
            apply(selection, to: &state)
        }
    }

    func update(heavyLoadRunner runner: Runner?) throws {
        let runnerBundle = try runner.map(prepareRunnerBundle(of:))
        userDefaultsRepository.heavyLoadRunnerID = runner?.id
        appStateClient.withLock { state in
            guard var selection = state.runnerSelections.latestValue else { return }
            selection.heavyLoad = runnerBundle
            apply(selection, to: &state)
        }
    }

    private func apply(_ selection: RunnerSelection, to state: inout AppState) {
        state.runnerSelections.send(selection)
        sendDisplayedRunnerBundle(in: &state)
    }

    private func sendDisplayedRunnerBundle(in state: inout AppState) {
        guard let selection = state.runnerSelections.latestValue else { return }
        let selected = selection.runnerBundle(for: state.cpuLoad.stage)
        let runnerBundle = if selected.runner.isCustom, selected.runner == selection.normal.runner {
            splittingFrames(of: selected, level: state.cpuLoad.level)
        } else {
            applyingLoadLevel(state.cpuLoad.level, to: selected)
        }
        guard runnerBundle != state.runnerBundles.latestValue else { return }
        state.runnerBundles.send(runnerBundle)
    }

    private func splittingFrames(of runnerBundle: RunnerBundle, level: Int) -> RunnerBundle {
        guard userDefaultsRepository.splitsFramesByLoadLevel,
              case let .keyFrameAnimation(frames) = runnerBundle.displayFormat,
              frames.count >= CPULoad.levelCount else {
            return runnerBundle
        }
        let start = level * frames.count / CPULoad.levelCount
        let end = (level + 1) * frames.count / CPULoad.levelCount
        return RunnerBundle(runner: runnerBundle.runner, frames: Array(frames[start ..< end]))
    }

    private func applyingLoadLevel(_ level: Int, to runnerBundle: RunnerBundle) -> RunnerBundle {
        guard runnerBundle.runner.source == .builtIn(.stormbreaker),
              stormbreaker.blueLevels.indices.contains(level) else {
            return runnerBundle
        }
        return RunnerBundle(runner: runnerBundle.runner, frames: stormbreaker.blueLevels[level])
    }

    private func findRunner(of id: Runner.ID) -> Runner? {
        if let kind = RunnerKind(rawValue: id) {
            Runner(kind: kind)
        } else {
            applicationSupportRepository.loadCustomRunner(of: id)
        }
    }

    func loadRunnerBundleList() {
        var runners = RunnerKind.allCases.map(Runner.init(kind:))
        runners.append(contentsOf: applicationSupportRepository.loadCustomRunners())
        let runnerBundles = runners.map { runner in
            if case let .builtIn(kind) = runner.source, kind.isStormbreaker {
                return RunnerBundle(runner: runner, frame: stormbreaker.frames[kind]?.first ?? .broken)
            }
            guard let name = runner.resourceNames().first,
                  let frame = try? prepareFrame(of: runner, with: name) else {
                return RunnerBundle(runner: runner, frame: .broken)
            }
            return RunnerBundle(runner: runner, frame: frame)
        }
        appStateClient.send(\.runnerBundleLists, runnerBundles)
    }

    func setup() throws {
        let runner = findRunner(of: userDefaultsRepository.runnerID) ?? .default
        do {
            try update(runner: runner)
        } catch {
            try update(runner: .default)
        }
        if let heavyLoadRunner = userDefaultsRepository.heavyLoadRunnerID.flatMap(findRunner(of:)) {
            try? update(heavyLoadRunner: heavyLoadRunner)
        }
        loadRunnerBundleList()
    }

    func update(splitsFramesByLoadLevel: Bool) {
        userDefaultsRepository.splitsFramesByLoadLevel = splitsFramesByLoadLevel
        appStateClient.withLock { state in
            sendDisplayedRunnerBundle(in: &state)
        }
    }

    func updateCPULoad(percent: Double?) {
        let threshold = userDefaultsRepository.heavyLoadThreshold
        appStateClient.withLock { state in
            let previousStage = state.cpuLoad.stage
            let previousLevel = state.cpuLoad.level
            state.cpuLoad.sample(percent: percent, threshold: threshold)
            guard state.cpuLoad.stage != previousStage || state.cpuLoad.level != previousLevel else { return }
            sendDisplayedRunnerBundle(in: &state)
        }
    }

    func updateRunnerSpeed(from cpuInfo: CPUInfo?) {
        let cpuValue = max(1.0, min(20.0, Float(cpuInfo?.percentage.value ?? .zero) / 5.0))
        let speed: Float = if userDefaultsRepository.speedDecreasesUnderLoad {
            0.5 * (21.0 - cpuValue)
        } else {
            cpuValue
        }
        appStateClient.send(\.runnerSpeeds, speed)
    }

    func resendCurrentRunnerBundle() {
        if let runnerBundle = appStateClient.withLock(\.runnerBundles.latestValue) {
            appStateClient.send(\.runnerBundles, runnerBundle)
        }
    }

    func validate(customRunnerName name: String, excluding excludedRunner: Runner? = nil) -> Bool {
        let runners = applicationSupportRepository.loadCustomRunners()
        return !runners.contains { runner in
            if runner.id != excludedRunner?.id, case let .custom(existingName) = runner.source {
                existingName == name
            } else {
                false
            }
        }
    }

    func convertToCustomFrame(from frameImage: FrameImage) throws -> Frame {
        let data = try frameImage.cgImage.pngData()
        return Frame.custom(data)
    }

    func loadFrameImages(of runner: Runner) throws -> [FrameImage] {
        try runner.resourceNames().map { name in
            guard let data = applicationSupportRepository.loadData(directory: runner.id, fileName: name, fileType: .png),
                  let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
                  let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
                throw RCNError.customRunner(.loadingFailed)
            }
            return FrameImage(id: uuidClient.create(), cgImage: cgImage)
        }
    }

    func add(customRunner runner: Runner, with frameImages: [FrameImage]) throws {
        let imageDataList = try frameImages.map {
            try $0.cgImage.pngData()
        }
        try saveFrameImageDataList(imageDataList, of: runner)
        let runners = applicationSupportRepository.loadCustomRunners()
        try applicationSupportRepository.saveCustomRunners(runners + [runner])
        loadRunnerBundleList()
    }

    func update(customRunner runner: Runner, with frameImages: [FrameImage]) throws {
        var runners = applicationSupportRepository.loadCustomRunners()
        guard let index = runners.firstIndex(where: { $0.id == runner.id }) else {
            throw RCNError.customRunner(.loadingFailed)
        }
        let imageDataList = try frameImages.map {
            try $0.cgImage.pngData()
        }
        try saveFrameImageDataList(imageDataList, of: runner)
        let resourceNames = runner.resourceNames()
        let staleResourceNames = runners[index].resourceNames().filter { !resourceNames.contains($0) }
        runners[index] = runner
        try applicationSupportRepository.saveCustomRunners(runners)
        staleResourceNames.forEach {
            applicationSupportRepository.delete(directory: runner.id, fileName: $0, fileType: .png)
        }
        let selection = appStateClient.withLock(\.runnerSelections.latestValue)
        if selection?.normal.id == runner.id {
            try update(runner: runner)
        }
        if selection?.heavyLoad?.id == runner.id {
            try update(heavyLoadRunner: runner)
        }
        loadRunnerBundleList()
    }

    func delete(customRunner runner: Runner) throws {
        var runners = applicationSupportRepository.loadCustomRunners()
        runners.removeAll { $0.id == runner.id }
        try applicationSupportRepository.saveCustomRunners(runners)
        applicationSupportRepository.delete(directory: runner.id)
        loadRunnerBundleList()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) throws {
        var runners = applicationSupportRepository.loadCustomRunners()
        runners.moveSubranges(RangeSet(source.rangeView), to: destination)
        try applicationSupportRepository.saveCustomRunners(runners)
        loadRunnerBundleList()
    }

    private func saveFrameImageDataList(_ imageDataList: [Data], of runner: Runner) throws {
        try imageDataList.enumerated().forEach { index, imageData in
            try applicationSupportRepository.saveData(
                directory: runner.id,
                fileName: "frame-\(index)",
                fileType: .png,
                data: imageData
            )
        }
    }
}
