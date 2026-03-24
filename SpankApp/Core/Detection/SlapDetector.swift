//
//  SlapDetector.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import Foundation

final class SlapDetector {
    private var minAmplitude: Double
    private var cooldown: TimeInterval
    private var baseline = SensorVector.zero
    private var hasBaseline = false
    private var sampleCount = 0
    private var lastTriggerAt = Date.distantPast

    init(minAmplitude: Double, cooldown: TimeInterval) {
        self.minAmplitude = minAmplitude
        self.cooldown = cooldown
    }

    func update(minAmplitude: Double, cooldown: TimeInterval) {
        self.minAmplitude = minAmplitude
        self.cooldown = cooldown
    }

    func reset() {
        baseline = .zero
        hasBaseline = false
        sampleCount = 0
        lastTriggerAt = .distantPast
    }

    func process(_ sample: RawAccelerometerSample) -> (SensorTelemetry, SlapDetection?) {
        let vector = SensorVector(x: sample.xG, y: sample.yG, z: sample.zG)
        sampleCount += 1

        if !hasBaseline {
            baseline = vector
            hasBaseline = true
            return (
                SensorTelemetry(vector: vector, delta: 0, lastReportAt: sample.timestamp),
                nil
            )
        }

        baseline = (baseline * 0.92) + (vector * 0.08)
        let deltaVector = vector - baseline
        let amplitude = deltaVector.magnitude
        let telemetry = SensorTelemetry(
            vector: vector,
            delta: amplitude,
            lastReportAt: sample.timestamp
        )

        guard sampleCount > 24 else {
            return (telemetry, nil)
        }

        guard amplitude >= minAmplitude else {
            return (telemetry, nil)
        }

        guard sample.timestamp.timeIntervalSince(lastTriggerAt) >= cooldown else {
            return (telemetry, nil)
        }

        lastTriggerAt = sample.timestamp
        let severity = severityForAmplitude(amplitude)
        let detection = SlapDetection(
            timestamp: sample.timestamp,
            amplitude: amplitude,
            severity: severity,
            vector: vector
        )
        return (telemetry, detection)
    }

    private func severityForAmplitude(_ amplitude: Double) -> SlapSeverity {
        if amplitude < minAmplitude * 1.8 {
            return .light
        }
        if amplitude < minAmplitude * 3.2 {
            return .medium
        }
        return .hard
    }
}

final class SlapIntensityTracker {
    private let halfLife: Double = 30
    private var scale: Double = 1
    private var score: Double = 0
    private var lastEventAt: Date?

    func configure(levelCount: Int, cooldown: TimeInterval) {
        guard levelCount > 0 else {
            scale = 1
            return
        }

        let steadyStateMax = 1.0 / (1.0 - pow(0.5, cooldown / halfLife))
        let computedScale = (steadyStateMax - 1.0) / log(Double(levelCount + 1))
        scale = computedScale.isFinite && computedScale > 0 ? computedScale : 1
    }

    func reset() {
        score = 0
        lastEventAt = nil
    }

    func record(at timestamp: Date) -> Double {
        if let lastEventAt {
            let elapsed = timestamp.timeIntervalSince(lastEventAt)
            score *= pow(0.5, elapsed / halfLife)
        }

        score += 1
        lastEventAt = timestamp
        return score
    }

    func level(for score: Double, count: Int) -> Int {
        guard count > 1 else { return 0 }
        let maxIndex = count - 1
        let value = Double(count) * (1.0 - exp(-(score - 1.0) / scale))
        return min(max(Int(value), 0), maxIndex)
    }
}
