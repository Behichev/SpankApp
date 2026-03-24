//
//  SpankTheme.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankThemePalette: Equatable {
    let accent: Color
    let accentSecondary: Color
    let accentHighlight: Color
    let backgroundTop: Color
    let backgroundMiddle: Color
    let backgroundBottom: Color
    let glowLeading: Color
    let glowTrailing: Color
    let surfaceTop: Color
    let surfaceBottom: Color
    let symbolName: String
    let curatorLabel: String
    let mixTitle: String
    let mixDescription: String
}

extension SpankMode {
    var themePalette: SpankThemePalette {
        switch self {
        case .pain:
            return SpankThemePalette(
                accent: Color(hex: 0xFF7A59),
                accentSecondary: Color(hex: 0xFFB567),
                accentHighlight: Color(hex: 0xFF4D42),
                backgroundTop: Color(hex: 0x170609),
                backgroundMiddle: Color(hex: 0x3F1016),
                backgroundBottom: Color(hex: 0x090A13),
                glowLeading: Color(hex: 0xFF693A),
                glowTrailing: Color(hex: 0xFF3562),
                surfaceTop: Color(hex: 0x35171A, opacity: 0.92),
                surfaceBottom: Color(hex: 0x120F19, opacity: 0.92),
                symbolName: "flame.fill",
                curatorLabel: "Impact Mix",
                mixTitle: "Pain Response Pack",
                mixDescription: "Hotter reds, sharper contrast and a heavier control deck for the protest-voice pack."
            )
        case .sexy:
            return SpankThemePalette(
                accent: Color(hex: 0xFF5AA5),
                accentSecondary: Color(hex: 0xFF8FD7),
                accentHighlight: Color(hex: 0xFF4D86),
                backgroundTop: Color(hex: 0x12050F),
                backgroundMiddle: Color(hex: 0x341028),
                backgroundBottom: Color(hex: 0x110B19),
                glowLeading: Color(hex: 0xFF419D),
                glowTrailing: Color(hex: 0xFF75D8),
                surfaceTop: Color(hex: 0x311425, opacity: 0.92),
                surfaceBottom: Color(hex: 0x120E19, opacity: 0.92),
                symbolName: "sparkles",
                curatorLabel: "After Dark",
                mixTitle: "Sexy Response Pack",
                mixDescription: "Rosy gradients and softer glow with a smoother, late-night editorial feel."
            )
        case .halo:
            return SpankThemePalette(
                accent: Color(hex: 0x69E5FF),
                accentSecondary: Color(hex: 0x93AFFF),
                accentHighlight: Color(hex: 0x4BA7FF),
                backgroundTop: Color(hex: 0x05141B),
                backgroundMiddle: Color(hex: 0x0B2740),
                backgroundBottom: Color(hex: 0x050915),
                glowLeading: Color(hex: 0x1BE7FF),
                glowTrailing: Color(hex: 0x4E77FF),
                surfaceTop: Color(hex: 0x11243A, opacity: 0.92),
                surfaceBottom: Color(hex: 0x0B101C, opacity: 0.92),
                symbolName: "gamecontroller.fill",
                curatorLabel: "Respawn Radio",
                mixTitle: "Halo Response Pack",
                mixDescription: "Cool cyan ambience and arcade energy for the most synthetic, game-like response set."
            )
        case .custom:
            return SpankThemePalette(
                accent: Color(hex: 0xF7B55F),
                accentSecondary: Color(hex: 0xF3DE8A),
                accentHighlight: Color(hex: 0xFF8E54),
                backgroundTop: Color(hex: 0x120D09),
                backgroundMiddle: Color(hex: 0x2B1E18),
                backgroundBottom: Color(hex: 0x0B0C12),
                glowLeading: Color(hex: 0xF7A45C),
                glowTrailing: Color(hex: 0xFFD37A),
                surfaceTop: Color(hex: 0x2D2018, opacity: 0.92),
                surfaceBottom: Color(hex: 0x101016, opacity: 0.92),
                symbolName: "folder.fill",
                curatorLabel: "Imported Clips",
                mixTitle: "Custom Library",
                mixDescription: "A neutral library mood for your own clips, while keeping the same glassy control surface."
            )
        }
    }
}
