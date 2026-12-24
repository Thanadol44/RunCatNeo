/*
 DashboardMenu.swift
 Model

 Created by Takuto Nakamura on 2026/09/28.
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

import AppKit
import DataSource
import Observation

@MainActor @Observable
public final class DashboardMenu: Composable {
    private let appStateClient: AppStateClient
    private let nsAppClient: NSAppClient
    private let nsWorkspaceClient: NSWorkspaceClient
    private let userDefaultsRepository: UserDefaultsRepository
    private let logService: LogService
    private let runnerService: RunnerService
    private let officialUpdateService: OfficialUpdateService

    @ObservationIgnored private var task: Task<Void, Never>?

    public var appName: String
    public var currentRunner: Runner?
    public var heavyLoadRunner: Runner?
    public var heavyLoadThreshold: Int
    public var splitsFramesByLoadLevel: Bool
    public var runnerBundleList: [RunnerBundle]
    public let isPreview = ProcessInfo.isPreview
    public let action: (Action) async -> Void

    public init(
        _ appDependencies: AppDependencies,
        appName: String? = nil,
        currentRunner: Runner? = nil,
        heavyLoadRunner: Runner? = nil,
        heavyLoadThreshold: Int? = nil,
        runnerBundleList: [RunnerBundle] = [],
        action: @escaping (Action) async -> Void = { _ in }
    ) {
        self.appStateClient = appDependencies.appStateClient
        self.nsAppClient = appDependencies.nsAppClient
        self.nsWorkspaceClient = appDependencies.nsWorkspaceClient
        self.userDefaultsRepository = .init(appDependencies.userDefaultsClient)
        self.logService = .init(appDependencies)
        self.runnerService = .init(appDependencies)
        self.officialUpdateService = .init(appDependencies)
        self.appName = appName ?? appStateClient.withLock(\.name)
        self.currentRunner = currentRunner
        self.heavyLoadRunner = heavyLoadRunner
        self.heavyLoadThreshold = heavyLoadThreshold ?? userDefaultsRepository.heavyLoadThreshold
        self.splitsFramesByLoadLevel = userDefaultsRepository.splitsFramesByLoadLevel
        self.runnerBundleList = runnerBundleList
        self.action = action
    }

    public func reduce(_ action: Action) async {
        switch action {
        case .viewAppeared:
            if let selection = appStateClient.withLock(\.runnerSelections.latestValue) {
                update(runnerSelection: selection)
            }
            runnerBundleList = appStateClient.withLock(\.runnerBundleLists.latestValue) ?? []
            task?.cancel()
            task = Task.immediate { [weak self, appStateClient] in
                await withTaskGroup { group in
                    group.addImmediateTask {
                        let stream = appStateClient.withLock(\.runnerSelections.stream)
                        for await value in stream {
                            self?.update(runnerSelection: value)
                        }
                    }
                    group.addImmediateTask {
                        let stream = appStateClient.withLock(\.runnerBundleLists.stream)
                        for await value in stream {
                            self?.update(runnerBundleList: value)
                        }
                    }
                }
            }

        case .viewDisappeared:
            task?.cancel()
            task = nil

        case let .runnerPickerSelected(runner):
            guard let runner else { return }
            do {
                try runnerService.update(runner: runner)
                currentRunner = runner
            } catch {
                logService.error(.switchingRunnerFailed(error))
            }

        case let .heavyLoadRunnerPickerSelected(runner):
            do {
                try runnerService.update(heavyLoadRunner: runner)
                heavyLoadRunner = runner
            } catch {
                logService.error(.switchingRunnerFailed(error))
            }

        case let .heavyLoadThresholdPickerSelected(threshold):
            heavyLoadThreshold = threshold
            userDefaultsRepository.heavyLoadThreshold = threshold

        case let .splitsFramesByLoadLevelToggled(isOn):
            splitsFramesByLoadLevel = isOn
            runnerService.update(splitsFramesByLoadLevel: isOn)

        case let .settingsButtonTapped(openSettings):
            nsAppClient.activate(true)
            openSettings()

        case let .officialUpdateButtonTapped(messages):
            let message = await officialUpdateMessage(from: messages)
            nsAppClient.activate(true)
            nsAppClient.runAlert(messages.title, message)

        case .activityMonitorButtonTapped:
            guard let url = nsWorkspaceClient.urlForApplication(.activityMonitor) else { return }
            nsWorkspaceClient.openApplication(url, .init())

        case let .aboutButtonTapped(body):
            nsAppClient.activate(true)
            nsAppClient.orderFrontStandardAboutPanel([
                NSApplication.AboutPanelOptionKey.credits: NSAttributedString(body)
            ])

        case let .openSourceLicenseButtonTapped(openWindow):
            nsAppClient.activate(true)
            openWindow(id: .openSourceLicense)

        case .reportIssueButtonTapped:
            _ = nsWorkspaceClient.open(URL.githubIssues)

        case .quitButtonTapped:
            nsAppClient.terminate(nil)

        case .debugSleepButtonTapped:
            nsWorkspaceClient.post(NSWorkspace.willSleepNotification, nil)

        case .debugWakeUpButtonTapped:
            nsWorkspaceClient.post(NSWorkspace.didWakeNotification, nil)
        }
    }

    private func officialUpdateMessage(from messages: OfficialUpdateMessages) async -> String {
        do {
            let count = try await officialUpdateService.countNewCommits()
            return count == .zero ? messages.upToDate : String(format: messages.availableFormat, count)
        } catch {
            return messages.failed
        }
    }

    private func update(runnerSelection: RunnerSelection) {
        currentRunner = runnerSelection.normal.runner
        heavyLoadRunner = runnerSelection.heavyLoad?.runner
    }

    private func update(runnerBundleList: [RunnerBundle]) {
        self.runnerBundleList = runnerBundleList
    }

    public enum Action: Sendable {
        case viewAppeared
        case viewDisappeared
        case runnerPickerSelected(Runner?)
        case heavyLoadRunnerPickerSelected(Runner?)
        case heavyLoadThresholdPickerSelected(Int)
        case splitsFramesByLoadLevelToggled(Bool)
        case settingsButtonTapped(OpenSettingsActionWrapper)
        case officialUpdateButtonTapped(OfficialUpdateMessages)
        case activityMonitorButtonTapped
        case aboutButtonTapped(AttributedString)
        case openSourceLicenseButtonTapped(OpenWindowActionWrapper)
        case reportIssueButtonTapped
        case quitButtonTapped
        case debugSleepButtonTapped
        case debugWakeUpButtonTapped
    }
}
