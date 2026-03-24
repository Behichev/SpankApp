//
//  SpankEngine.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import Foundation

struct SpankEngineCallbacks {
    var onStatus: (String, Bool) -> Void = { _, _ in }
    var onRunningChanged: (Bool) -> Void = { _ in }
    var onTelemetry: (SensorTelemetry) -> Void = { _ in }
    var onDetection: (EventLogEntry) -> Void = { _ in }
    var onCustomFilesChanged: (Int) -> Void = { _ in }
}

private struct RecentItemPicker<Item: Hashable> {
    private var recentItems: [Item] = []

    mutating func reset() {
        recentItems.removeAll()
    }

    mutating func pick(from items: [Item], preferredItems: [Item] = []) -> Item? {
        let uniqueItems = deduplicated(items)
        guard !uniqueItems.isEmpty else { return nil }

        let uniquePreferred = deduplicated(preferredItems).filter { uniqueItems.contains($0) }

        if let item = selectableItems(from: uniquePreferred).randomElement() {
            record(item, totalCount: uniqueItems.count)
            return item
        }

        if let item = selectableItems(from: uniqueItems).randomElement() {
            record(item, totalCount: uniqueItems.count)
            return item
        }

        let fallbackPool = uniquePreferred.isEmpty ? uniqueItems : uniquePreferred
        guard let item = fallbackPool.randomElement() else { return nil }

        record(item, totalCount: uniqueItems.count)
        return item
    }

    private func selectableItems(from items: [Item]) -> [Item] {
        items.filter { !recentItems.contains($0) }
    }

    private func deduplicated(_ items: [Item]) -> [Item] {
        var seen = Set<Item>()
        return items.filter { seen.insert($0).inserted }
    }

    private mutating func record(_ item: Item, totalCount: Int) {
        recentItems.removeAll { $0 == item }
        recentItems.append(item)

        let limit = historyLimit(for: totalCount)
        if recentItems.count > limit {
            recentItems.removeFirst(recentItems.count - limit)
        }
    }

    private func historyLimit(for totalCount: Int) -> Int {
        guard totalCount > 1 else { return 1 }
        return min(max(1, totalCount / 2), 4)
    }
}

final class SpankEngine {
    private let callbacks: SpankEngineCallbacks
    private let helperClient = MotionAccessHelperClient()
    private let audioEngine = AudioResponseEngine()
    private var configuration = SpankConfiguration()
    private var slapCount = 0
    private var isRunning = false
    private var sexyTracker = SlapIntensityTracker()
    private var customFiles: [URL] = []
    private var painClipPicker = RecentItemPicker<URL>()
    private var haloClipPicker = RecentItemPicker<URL>()
    private var sexyClipPicker = RecentItemPicker<URL>()
    private var customClipPicker = RecentItemPicker<URL>()
    private var painLinePicker = RecentItemPicker<String>()
    private var haloLinePicker = RecentItemPicker<String>()
    private var sexyLinePicker = RecentItemPicker<String>()

    init(callbacks: SpankEngineCallbacks) {
        self.callbacks = callbacks

        helperClient.onTelemetry = { [weak self] telemetry in
            self?.callbacks.onTelemetry(telemetry.asTelemetry())
        }

        helperClient.onDetection = { [weak self] detection in
            self?.handleDetection(detection.asDetection())
        }

        helperClient.onState = { [weak self] state in
            self?.isRunning = state.isMonitoring
            self?.callbacks.onStatus(state.message, state.isError)
            self?.callbacks.onRunningChanged(state.isMonitoring)
        }

        helperClient.onConnectionInvalidated = { [weak self] in
            self?.isRunning = false
            self?.callbacks.onRunningChanged(false)
            self?.callbacks.onStatus("Lost connection to the privileged helper.", true)
        }
    }

    func start(with configuration: SpankConfiguration) {
        updateConfiguration(configuration)
        resetResponseHistory()
        slapCount = 0
        let helperConfiguration = HelperMonitorConfiguration(
            minAmplitude: configuration.minAmplitude,
            cooldownMilliseconds: Int((configuration.cooldown * 1_000).rounded())
        )

        helperClient.startMonitoring(with: helperConfiguration) { [weak self] result in
            switch result {
            case .success:
                self?.isRunning = true
                self?.callbacks.onRunningChanged(true)
                self?.callbacks.onStatus("Waiting for helper telemetry...", false)
            case .failure(let error):
                self?.isRunning = false
                self?.callbacks.onRunningChanged(false)
                self?.callbacks.onStatus(error.localizedDescription, true)
            }
        }
    }

    func stop() {
        helperClient.stopMonitoring { [weak self] in
            self?.isRunning = false
            self?.callbacks.onRunningChanged(false)
            self?.callbacks.onStatus("Monitoring stopped.", false)
        }
    }

    func updateConfiguration(_ configuration: SpankConfiguration) {
        self.configuration = configuration
        sexyTracker.configure(
            levelCount: ResponseLibrary.sexy.count,
            cooldown: configuration.cooldown
        )
        reloadCustomFilesIfNeeded()

        guard isRunning else { return }

        let helperConfiguration = HelperMonitorConfiguration(
            minAmplitude: configuration.minAmplitude,
            cooldownMilliseconds: Int((configuration.cooldown * 1_000).rounded())
        )
        helperClient.updateConfiguration(with: helperConfiguration) { [weak self] result in
            if case .failure(let error) = result {
                self?.callbacks.onStatus(error.localizedDescription, true)
            }
        }
    }

    func triggerTestResponse() {
        let detection = SlapDetection(
            timestamp: Date(),
            amplitude: max(configuration.minAmplitude + 0.12, 0.24),
            severity: .medium,
            vector: SensorVector(x: 0.1, y: 0.2, z: 1.0)
        )
        handleDetection(detection)
    }

    private func handleDetection(_ detection: SlapDetection) {
        slapCount += 1
        let response = makeResponse(for: detection)

        audioEngine.play(
            response: response,
            amplitude: detection.amplitude,
            speed: configuration.speed,
            volumeScaling: configuration.volumeScaling
        )

        let entry = EventLogEntry(
            timestamp: detection.timestamp,
            mode: configuration.mode,
            severity: detection.severity,
            amplitude: detection.amplitude,
            response: response.label
        )

        callbacks.onDetection(entry)
        callbacks.onStatus(
            "Slap #\(slapCount) • \(String(format: "%.3f", detection.amplitude)) g",
            false
        )
    }

    private func makeResponse(for detection: SlapDetection) -> ResponseDescriptor {
        switch configuration.mode {
        case .pain:
            let painClips = bundledAudioClips(in: "pain")
            if let clip = painClipPicker.pick(from: painClips) {
                return ResponseDescriptor(
                    label: prettifyClipName(clip),
                    spokenText: nil,
                    audioURL: clip
                )
            }
            let line = painLinePicker.pick(from: ResponseLibrary.pain)
                ?? ResponseLibrary.randomLine(for: .pain)
            return ResponseDescriptor(label: line, spokenText: line, audioURL: nil)
        case .halo:
            let haloClips = bundledAudioClips(in: "halo")
            if let clip = haloClipPicker.pick(from: haloClips) {
                return ResponseDescriptor(
                    label: prettifyClipName(clip),
                    spokenText: nil,
                    audioURL: clip
                )
            }
            let line = haloLinePicker.pick(from: ResponseLibrary.halo)
                ?? ResponseLibrary.randomLine(for: .halo)
            return ResponseDescriptor(label: line, spokenText: line, audioURL: nil)
        case .sexy:
            let sexyClips = bundledAudioClips(in: "sexy")
            let score = sexyTracker.record(at: detection.timestamp)
            if !sexyClips.isEmpty {
                let index = sexyTracker.level(for: score, count: sexyClips.count)
                let clip = sexyClipPicker.pick(
                    from: sexyClips,
                    preferredItems: preferredItems(in: sexyClips, around: index)
                ) ?? sexyClips[index]
                return ResponseDescriptor(
                    label: prettifyClipName(clip),
                    spokenText: nil,
                    audioURL: clip
                )
            }
            let index = sexyTracker.level(for: score, count: ResponseLibrary.sexy.count)
            let line = sexyLinePicker.pick(
                from: ResponseLibrary.sexy,
                preferredItems: preferredItems(in: ResponseLibrary.sexy, around: index)
            ) ?? ResponseLibrary.sexy[index]
            return ResponseDescriptor(label: line, spokenText: line, audioURL: nil)
        case .custom:
            guard let file = customClipPicker.pick(from: customFiles) else {
                let fallback = "No custom clips found."
                return ResponseDescriptor(label: fallback, spokenText: fallback, audioURL: nil)
            }
            return ResponseDescriptor(label: file.lastPathComponent, spokenText: nil, audioURL: file)
        }
    }

    private func bundledAudioClips(in folder: String) -> [URL] {
        guard let baseURL = Bundle.main.resourceURL?.appendingPathComponent("Audio/\(folder)", isDirectory: true) else {
            return []
        }

        let allowedExtensions = Set(["mp3", "m4a", "wav", "aiff", "caf"])

        guard let files = try? FileManager.default.contentsOfDirectory(at: baseURL, includingPropertiesForKeys: nil) else {
            return []
        }

        return files
            .filter { allowedExtensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private func prettifyClipName(_ url: URL) -> String {
        let stem = url.deletingPathExtension().lastPathComponent
        let trimmed = stem.replacingOccurrences(of: #"^\d+_?"#, with: "", options: .regularExpression)
        return trimmed.replacingOccurrences(of: "_", with: " ")
    }

    private func reloadCustomFilesIfNeeded() {
        guard configuration.mode == .custom else {
            callbacks.onCustomFilesChanged(customFiles.count)
            return
        }

        guard let folder = configuration.customFolderURL else {
            customFiles = []
            customClipPicker.reset()
            callbacks.onCustomFilesChanged(0)
            return
        }

        let allowedExtensions = Set(["mp3", "m4a", "wav", "aiff", "caf"])

        do {
            let files = try FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: nil
            )
            customFiles = files
                .filter { url in
                allowedExtensions.contains(url.pathExtension.lowercased())
            }
                .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            customClipPicker.reset()
            callbacks.onCustomFilesChanged(customFiles.count)
        } catch {
            customFiles = []
            customClipPicker.reset()
            callbacks.onCustomFilesChanged(0)
            callbacks.onStatus("Unable to read the custom clip folder.", true)
        }
    }

    private func resetResponseHistory() {
        painClipPicker.reset()
        haloClipPicker.reset()
        sexyClipPicker.reset()
        customClipPicker.reset()
        painLinePicker.reset()
        haloLinePicker.reset()
        sexyLinePicker.reset()
    }

    private func preferredItems<Item>(in items: [Item], around index: Int, radius: Int = 1) -> [Item] {
        guard !items.isEmpty else { return [] }

        var preferred: [Item] = []
        let safeIndex = min(max(0, index), items.count - 1)
        preferred.append(items[safeIndex])

        guard radius > 0 else { return preferred }

        for offset in 1...radius {
            let lowerIndex = safeIndex - offset
            if lowerIndex >= 0 {
                preferred.append(items[lowerIndex])
            }

            let upperIndex = safeIndex + offset
            if upperIndex < items.count {
                preferred.append(items[upperIndex])
            }
        }

        return preferred
    }
}
