//
//  MotionAccessSupport.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import Foundation

enum MotionAccessConstants {
    static let appBundleIdentifier = "com.behichev.SpankApp"
    static let helperBundleIdentifier = "com.behichev.SpankApp.MotionAccessHelper"
    static let helperExecutableName = "MotionAccessHelper"
    static let machServiceName = "com.behichev.SpankApp.MotionAccessXPC"
    static let launchDaemonPlistName = "com.behichev.SpankApp.MotionAccessHelper.plist"
}

enum HelperRegistrationStatus: Equatable {
    case enabled
    case requiresApproval
    case notRegistered
    case notFound
    case unavailable

    var title: String {
        switch self {
        case .enabled:
            return "Motion Access Enabled"
        case .requiresApproval:
            return "Approval Needed"
        case .notRegistered:
            return "Motion Access Disabled"
        case .notFound:
            return "Helper Not Embedded"
        case .unavailable:
            return "Unavailable"
        }
    }

    var detail: String {
        switch self {
        case .enabled:
            return "The privileged helper is registered and can launch on demand."
        case .requiresApproval:
            return "The helper is registered, but macOS still needs approval in System Settings > Login Items."
        case .notRegistered:
            return "Install the privileged helper to trigger the system authorization flow for motion access."
        case .notFound:
            return "The app bundle does not contain the helper daemon or its launchd plist in the expected locations."
        case .unavailable:
            return "This feature requires macOS 13 or later."
        }
    }

    var isReady: Bool {
        self == .enabled
    }
}

struct HelperMonitorConfiguration: Codable, Equatable {
    var minAmplitude: Double
    var cooldownMilliseconds: Int
}

struct HelperTelemetryMessage: Codable, Equatable {
    var x: Double
    var y: Double
    var z: Double
    var delta: Double
    var timestamp: Date

    func asTelemetry() -> SensorTelemetry {
        SensorTelemetry(
            vector: SensorVector(x: x, y: y, z: z),
            delta: delta,
            lastReportAt: timestamp
        )
    }
}

struct HelperDetectionMessage: Codable, Equatable {
    var amplitude: Double
    var severity: SlapSeverity
    var timestamp: Date

    func asDetection() -> SlapDetection {
        SlapDetection(
            timestamp: timestamp,
            amplitude: amplitude,
            severity: severity,
            vector: .zero
        )
    }
}

struct HelperStateMessage: Codable, Equatable {
    var message: String
    var isError: Bool
    var isMonitoring: Bool
}

enum MotionAccessHelperError: LocalizedError {
    case noConnection
    case invalidResponse
    case encodingFailed
    case unavailable

    var errorDescription: String? {
        switch self {
        case .noConnection:
            return "Unable to create an XPC connection to the privileged helper."
        case .invalidResponse:
            return "The privileged helper returned malformed data."
        case .encodingFailed:
            return "Unable to encode the helper configuration payload."
        case .unavailable:
            return "The privileged helper API is unavailable on this version of macOS."
        }
    }
}

@objc protocol MotionAccessHelperProtocol {
    func ping(withReply reply: @escaping (NSString) -> Void)
    func startMonitoring(with configurationData: Data, withReply reply: @escaping (NSError?) -> Void)
    func updateConfiguration(_ configurationData: Data, withReply reply: @escaping (NSError?) -> Void)
    func stopMonitoring(withReply reply: @escaping () -> Void)
}

@objc protocol MotionAccessEventSinkProtocol {
    func didEmitTelemetry(_ telemetryData: Data)
    func didDetectSlap(_ detectionData: Data)
    func didUpdateState(_ stateData: Data)
}
