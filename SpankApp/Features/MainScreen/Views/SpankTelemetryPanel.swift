//
//  SpankTelemetryPanel.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankTelemetryPanel: View {
    @ObservedObject var viewModel: SpankViewModel
    let theme: SpankThemePalette

    private var thresholdProgress: Double {
        guard viewModel.minAmplitude > 0 else {
            return 0
        }

        return min(max(viewModel.telemetry.delta / viewModel.minAmplitude, 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.panelSpacing) {
            SpankSectionHeading(
                title: "Telemetry",
                subtitle: "Live SPU vector data and threshold progress, styled like a compact now-playing inspector."
            )

            liveDeltaCard
            metricsCard

            SpankInfoCard(
                title: "Current implementation",
                message: "The detector reads raw Apple SPU HID accelerometer reports, maintains a baseline filter and triggers only when the delta magnitude crosses the configured threshold outside the cooldown window.",
                theme: theme
            )
        }
        .spankPanel(theme: theme)
    }

    private var liveDeltaCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            Text("Live delta")
                .font(.spankEyebrow)
                .foregroundStyle(theme.accentSecondary)

            HStack(
                alignment: .firstTextBaseline,
                spacing: SpankUI.Layout.smallSpacing
            ) {
                Text(String(format: "%.3f", viewModel.telemetry.delta))
                    .font(.spankTelemetryValue)
                    .foregroundStyle(.white)

                Text("g")
                    .font(
                        .system(
                            size: SpankUI.Typography.telemetryUnitSize,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
            }

            ProgressView(value: thresholdProgress)
                .progressViewStyle(.linear)
                .tint(theme.accent)

            Text(thresholdDescription)
                .font(.spankCaption)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
        }
        .spankInsetCard(theme: theme)
    }

    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.metricStackSpacing) {
            SpankMetricRow(
                title: "Vector X",
                value: String(format: "%.3f g", viewModel.telemetry.vector.x)
            )
            SpankMetricRow(
                title: "Vector Y",
                value: String(format: "%.3f g", viewModel.telemetry.vector.y)
            )
            SpankMetricRow(
                title: "Vector Z",
                value: String(format: "%.3f g", viewModel.telemetry.vector.z)
            )
            SpankMetricRow(
                title: "Custom clips",
                value: "\(viewModel.customClipCount)"
            )
            SpankMetricRow(
                title: "Last report",
                value: viewModel.lastReportDescription
            )
        }
        .spankInsetCard(theme: theme)
    }

    private var thresholdDescription: String {
        if thresholdProgress >= 1 {
            return "Detector threshold exceeded."
        }

        return "Monitoring for \(String(format: "%.2f g", viewModel.minAmplitude)) impact threshold."
    }
}
