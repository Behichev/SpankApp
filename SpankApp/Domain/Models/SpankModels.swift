//
//  SpankModels.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import Foundation

enum SpankMode: String, CaseIterable, Identifiable, Codable {
    case pain
    case sexy
    case halo
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pain:
            return "Pain"
        case .sexy:
            return "Sexy"
        case .halo:
            return "Halo"
        case .custom:
            return "Custom"
        }
    }

    var subtitle: String {
        switch self {
        case .pain:
            return "Random protest voice lines"
        case .sexy:
            return "Escalates with slap frequency"
        case .halo:
            return "Arcade death-call energy"
        case .custom:
            return "Play clips from your folder"
        }
    }
}

struct SpankConfiguration: Equatable {
    var mode: SpankMode = .pain
    var minAmplitude: Double = 0.12
    var cooldown: TimeInterval = 0.75
    var speed: Double = 1.0
    var volumeScaling: Bool = false
    var customFolderURL: URL?
}

struct SensorVector: Equatable {
    var x: Double
    var y: Double
    var z: Double

    static let zero = SensorVector(x: 0, y: 0, z: 0)

    var magnitude: Double {
        sqrt((x * x) + (y * y) + (z * z))
    }

    static func + (lhs: SensorVector, rhs: SensorVector) -> SensorVector {
        SensorVector(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
    }

    static func - (lhs: SensorVector, rhs: SensorVector) -> SensorVector {
        SensorVector(x: lhs.x - rhs.x, y: lhs.y - rhs.y, z: lhs.z - rhs.z)
    }

    static func * (lhs: SensorVector, rhs: Double) -> SensorVector {
        SensorVector(x: lhs.x * rhs, y: lhs.y * rhs, z: lhs.z * rhs)
    }
}

struct SensorTelemetry: Equatable {
    var vector: SensorVector
    var delta: Double
    var lastReportAt: Date

    static let empty = SensorTelemetry(
        vector: .zero,
        delta: 0,
        lastReportAt: .distantPast
    )
}

enum SlapSeverity: String, Codable {
    case light
    case medium
    case hard
}

struct SlapDetection {
    var timestamp: Date
    var amplitude: Double
    var severity: SlapSeverity
    var vector: SensorVector
}

struct ResponseDescriptor {
    var label: String
    var spokenText: String?
    var audioURL: URL?
}

struct EventLogEntry: Identifiable {
    let id = UUID()
    var timestamp: Date
    var mode: SpankMode
    var severity: SlapSeverity
    var amplitude: Double
    var response: String
}
