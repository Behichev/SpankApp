//
//  SpankUIStyle.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

enum SpankUI {
    enum Layout {
        static let windowMinWidth: CGFloat = 1120
        static let windowMinHeight: CGFloat = 820
        static let screenPadding: CGFloat = 32
        static let maxContentWidth: CGFloat = 1220
        static let menuBarWidth: CGFloat = 372
        static let menuBarOuterPadding: CGFloat = 12
        static let sectionSpacing: CGFloat = 28
        static let panelSpacing: CGFloat = 22
        static let panelPadding: CGFloat = 24
        static let cardPadding: CGFloat = 18
        static let largeSpacing: CGFloat = 16
        static let compactSpacing: CGFloat = 12
        static let smallSpacing: CGFloat = 8
        static let microSpacing: CGFloat = 6
        static let heroSpacing: CGFloat = 24
        static let tagSpacing: CGFloat = 10
        static let controlTileMinWidth: CGFloat = 164
        static let heroCardWidth: CGFloat = 360
        static let telemetryWidth: CGFloat = 352
        static let artworkSize: CGFloat = 108
        static let headerLeadMaxWidth: CGFloat = 760
        static let modeCardArtworkSize: CGFloat = 42
        static let eventRankWidth: CGFloat = 28
        static let eventAccentWidth: CGFloat = 4
        static let eventAccentHeight: CGFloat = 46
        static let badgeHorizontalPadding: CGFloat = 12
        static let badgeVerticalPadding: CGFloat = 6
        static let statusBadgeHorizontalPadding: CGFloat = 14
        static let statusBadgeVerticalPadding: CGFloat = 10
        static let pillHorizontalPadding: CGFloat = 8
        static let pillVerticalPadding: CGFloat = 4
        static let buttonHorizontalPadding: CGFloat = 18
        static let buttonVerticalPadding: CGFloat = 12
        static let dividerHeight: CGFloat = 1
        static let metricStackSpacing: CGFloat = 14
        static let orbLeadingSize: CGFloat = 540
        static let orbTrailingSize: CGFloat = 620
        static let orbLeadingOffset = CGSize(width: -340, height: -280)
        static let orbTrailingOffset = CGSize(width: 360, height: 260)
    }

    enum CornerRadius {
        static let panel: CGFloat = 30
        static let card: CGFloat = 22
        static let artwork: CGFloat = 28
        static let pill: CGFloat = 999
    }

    enum Typography {
        static let heroSize: CGFloat = 60
        static let subtitleSize: CGFloat = 20
        static let mixTitleSize: CGFloat = 24
        static let mixModeTitleSize: CGFloat = 28
        static let telemetryValueSize: CGFloat = 40
        static let telemetryUnitSize: CGFloat = 18
        static let artworkSymbolSize: CGFloat = 34
        static let modeCardSymbolSize: CGFloat = 18
        static let modeCardSelectionSize: CGFloat = 17
    }

    enum Opacity {
        static let strongText: Double = 0.9
        static let secondaryText: Double = 0.72
        static let tertiaryText: Double = 0.58
        static let subtleFill: Double = 0.08
        static let insetFill: Double = 0.1
        static let stroke: Double = 0.1
        static let shadow: Double = 0.22
    }

    enum Shadow {
        static let radius: CGFloat = 36
        static let y: CGFloat = 18
    }
}

extension Font {
    static let spankHero = Font.system(
        size: SpankUI.Typography.heroSize,
        weight: .bold
    )
    static let spankSectionTitle = Font.system(size: 18, weight: .semibold)
    static let spankTitle = Font.system(size: 15, weight: .semibold)
    static let spankBody = Font.system(size: 14)
    static let spankCaption = Font.system(size: 12, weight: .medium)
    static let spankStatus = Font.system(size: 14, weight: .semibold)
    static let spankEyebrow = Font.system(size: 12, weight: .semibold)
    static let spankMono = Font.system(size: 12, weight: .medium, design: .monospaced)
    static let spankMonoSmall = Font.system(size: 11, weight: .medium, design: .monospaced)
    static let spankTelemetryValue = Font.system(
        size: SpankUI.Typography.telemetryValueSize,
        weight: .bold,
        design: .rounded
    )
}

extension Color {
    init(hex: UInt, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
