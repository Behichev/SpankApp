//
//  SpankViewModel.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import AppKit
import Combine

@MainActor
final class SpankViewModel: ObservableObject {
    private enum Constants {
        static let maxEventCount = 24
    }

    @Published var selectedMode: SpankMode = .pain
    @Published var minAmplitude: Double = 0.12
    @Published var cooldownMilliseconds: Double = 750
    @Published var speed: Double = 1.0
    @Published var volumeScaling = false
    @Published var customFolderURL: URL?

    @Published var customClipCount = 0
    @Published var isMonitoring = false
    @Published var statusMessage = "Idle."
    @Published var statusIsError = false
    @Published var telemetry = SensorTelemetry.empty
    @Published var events: [EventLogEntry] = []
    @Published var helperRegistrationStatus: HelperRegistrationStatus = .notRegistered

    private let modeSelectionController: SpankModeSelectionController
    private let helperManager = MotionAccessHelperManager()
    private var cancellables = Set<AnyCancellable>()

    private lazy var engine = SpankEngine(
        callbacks: SpankEngineCallbacks(
            onStatus: { [weak self] message, isError in
                Task { @MainActor in
                    self?.statusMessage = message
                    self?.statusIsError = isError
                }
            },
            onRunningChanged: { [weak self] isRunning in
                Task { @MainActor in
                    self?.isMonitoring = isRunning
                }
            },
            onTelemetry: { [weak self] telemetry in
                Task { @MainActor in
                    self?.telemetry = telemetry
                }
            },
            onDetection: { [weak self] entry in
                Task { @MainActor in
                    guard let self else { return }
                    self.events.insert(entry, at: 0)
                    if self.events.count > Constants.maxEventCount {
                        self.events.removeLast(
                            self.events.count - Constants.maxEventCount
                        )
                    }
                }
            },
            onCustomFilesChanged: { [weak self] count in
                Task { @MainActor in
                    self?.customClipCount = count
                }
            }
        )
    )

    init(modeSelectionController: SpankModeSelectionController? = nil) {
        let modeSelectionController = modeSelectionController ?? SpankModeSelectionController.shared
        self.modeSelectionController = modeSelectionController
        selectedMode = modeSelectionController.selectedMode
        bindDockThemeSelection()
        refreshHelperStatus()
    }

    var permissionSummary: String {
        helperRegistrationStatus.detail
    }

    var needsMotionAccessSetup: Bool {
        !helperRegistrationStatus.isReady
    }

    var helperActionHint: String {
        let baseHint: String

        switch helperRegistrationStatus {
        case .enabled:
            baseHint = "The app no longer needs to run as root. macOS launches the helper only when needed."
        case .requiresApproval:
            baseHint = "If macOS asks for approval, use the System Settings button and enable the background item."
        case .notRegistered:
            baseHint = "Use Enable Motion Access to trigger the system authorization dialog."
        case .notFound:
            baseHint = "The helper payload is missing from the app bundle. Rebuild the app if this persists."
        case .unavailable:
            baseHint = "This flow requires macOS 13 or later."
        }

        guard shouldRecommendApplicationsInstall else {
            return baseHint
        }

        return "\(baseHint) For reliable daemon registration, run the signed app from /Applications."
    }

    var customFolderDescription: String {
        guard let customFolderURL else {
            return "No folder selected"
        }
        return customFolderURL.path(percentEncoded: false)
    }

    var lastReportDescription: String {
        guard telemetry.lastReportAt != .distantPast else {
            return "No reports"
        }
        return telemetry.lastReportAt.formatted(date: .omitted, time: .standard)
    }

    func toggleMonitoring() {
        if isMonitoring {
            engine.stop()
        } else {
            refreshHelperStatus()

            guard helperRegistrationStatus.isReady else {
                statusMessage = helperRegistrationStatus.detail
                statusIsError = helperRegistrationStatus != .requiresApproval
                return
            }
            engine.start(with: currentConfiguration())
        }
    }

    func syncConfiguration() {
        engine.updateConfiguration(currentConfiguration())
    }

    func selectMode(_ mode: SpankMode) {
        modeSelectionController.setSelectedMode(mode)
        applySelectedMode(mode)
    }

    private func bindDockThemeSelection() {
        modeSelectionController.$selectedMode
            .removeDuplicates()
            .sink { [weak self] mode in
                self?.applySelectedMode(mode)
            }
            .store(in: &cancellables)
    }

    private func applySelectedMode(_ mode: SpankMode) {
        guard selectedMode != mode else {
            return
        }

        selectedMode = mode
        syncConfiguration()
    }

    func updateMinAmplitude(_ newValue: Double) {
        minAmplitude = newValue
        syncConfiguration()
    }

    func updateCooldownMilliseconds(_ newValue: Double) {
        cooldownMilliseconds = newValue
        syncConfiguration()
    }

    func updatePlaybackSpeed(_ newValue: Double) {
        speed = newValue
        syncConfiguration()
    }

    func setVolumeScaling(_ isEnabled: Bool) {
        volumeScaling = isEnabled
        syncConfiguration()
    }

    func enableMotionAccess() {
        do {
            helperRegistrationStatus = try helperManager.enableMotionAccess()

            switch helperRegistrationStatus {
            case .enabled:
                statusMessage = "Motion access enabled."
                statusIsError = false
            case .requiresApproval:
                statusMessage = "Approve the helper in System Settings > Login Items."
                statusIsError = false
                helperManager.openSystemSettings()
            case .notRegistered, .notFound, .unavailable:
                statusMessage = helperRegistrationStatus.detail
                statusIsError = true
            }
        } catch {
            refreshHelperStatus()
            if helperRegistrationStatus == .requiresApproval {
                statusMessage = "Approve the helper in System Settings > Login Items."
                statusIsError = false
                helperManager.openSystemSettings()
            } else {
                statusMessage = error.localizedDescription
                statusIsError = true
            }
        }
    }

    func openMotionAccessSettings() {
        helperManager.openSystemSettings()
    }

    func triggerTestResponse() {
        engine.triggerTestResponse()
    }

    func chooseCustomFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose"

        if panel.runModal() == .OK {
            customFolderURL = panel.url
            syncConfiguration()
        }
    }

    func refreshHelperStatus() {
        helperRegistrationStatus = helperManager.currentStatus()
    }

    private var shouldRecommendApplicationsInstall: Bool {
        guard #available(macOS 13, *) else {
            return false
        }

        let bundlePath = Bundle.main.bundleURL.path(percentEncoded: false)
        return !bundlePath.hasPrefix("/Applications/")
    }

    private func currentConfiguration() -> SpankConfiguration {
        SpankConfiguration(
            mode: selectedMode,
            minAmplitude: minAmplitude,
            cooldown: cooldownMilliseconds / 1_000,
            speed: speed,
            volumeScaling: volumeScaling,
            customFolderURL: customFolderURL
        )
    }
}
