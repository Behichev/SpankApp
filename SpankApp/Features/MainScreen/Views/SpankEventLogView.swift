//
//  SpankEventLogView.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankEventLogView: View {
    @ObservedObject var viewModel: SpankViewModel
    let theme: SpankThemePalette

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.panelSpacing) {
            SpankSectionHeading(
                title: "Recent Hits",
                subtitle: "Playlist-style history of detected impacts and the response clip that fired."
            )

            if viewModel.events.isEmpty {
                SpankInfoCard(
                    title: "No events yet",
                    message: "Start monitoring and tap the MacBook chassis. You can also fire a test response without waiting for hardware events.",
                    theme: theme
                )
            } else {
                VStack(spacing: SpankUI.Layout.compactSpacing) {
                    ForEach(Array(viewModel.events.enumerated()), id: \.element.id) { index, event in
                        SpankEventRow(
                            rank: index + 1,
                            event: event
                        )
                    }
                }
            }
        }
        .spankPanel(theme: theme)
    }
}

private struct SpankEventRow: View {
    let rank: Int
    let event: EventLogEntry

    private var modeTheme: SpankThemePalette {
        event.mode.themePalette
    }

    private var severityColor: Color {
        switch event.severity {
        case .light:
            return Color(hex: 0xF6C560)
        case .medium:
            return Color(hex: 0xFF8F58)
        case .hard:
            return Color(hex: 0xFF586C)
        }
    }

    var body: some View {
        HStack(spacing: SpankUI.Layout.cardPadding) {
            Text(String(format: "%02d", rank))
                .font(.spankMono)
                .foregroundStyle(Color.white.opacity(0.42))
                .frame(width: SpankUI.Layout.eventRankWidth, alignment: .leading)

            RoundedRectangle(cornerRadius: 999, style: .continuous)
                .fill(modeTheme.accent)
                .frame(
                    width: SpankUI.Layout.eventAccentWidth,
                    height: SpankUI.Layout.eventAccentHeight
                )

            VStack(alignment: .leading, spacing: SpankUI.Layout.microSpacing) {
                HStack(spacing: SpankUI.Layout.smallSpacing) {
                    Text(event.response)
                        .font(.spankTitle)
                        .foregroundStyle(.white)

                    Text(event.severity.rawValue.uppercased())
                        .font(.spankMonoSmall)
                        .foregroundStyle(severityColor)
                        .padding(.horizontal, SpankUI.Layout.pillHorizontalPadding)
                        .padding(.vertical, SpankUI.Layout.pillVerticalPadding)
                        .background(
                            Capsule(style: .continuous)
                                .fill(severityColor.opacity(0.14))
                        )
                }

                Text("\(event.mode.title) • \(event.timestamp.formatted(date: .omitted, time: .standard))")
                    .font(.spankCaption)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
            }

            Spacer(minLength: SpankUI.Layout.compactSpacing)

            Text(String(format: "%.3f g", event.amplitude))
                .font(.spankMono)
                .foregroundStyle(.white)
        }
        .spankInsetCard(theme: modeTheme)
    }
}
