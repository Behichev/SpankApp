//
//  SpankMenuBarView.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankMenuBarView: View {
    @Environment(\.openWindow) private var openWindow
    @ObservedObject var viewModel: SpankViewModel

    private let menuModes = SpankMode.allCases

    private var theme: SpankThemePalette {
        viewModel.selectedMode.themePalette
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.largeSpacing) {
            header

            if viewModel.needsMotionAccessSetup {
                motionAccessCard
            }

            modeGrid

            if viewModel.selectedMode == .custom {
                customFolderCard
            }

            telemetryCard
            actionButtons
        }
        .frame(width: SpankUI.Layout.menuBarWidth)
        .spankPanel(theme: theme)
        .padding(SpankUI.Layout.menuBarOuterPadding)
        .onAppear {
            viewModel.refreshHelperStatus()
        }
    }

    private var header: some View {
        HStack(spacing: SpankUI.Layout.compactSpacing) {
            ZStack {
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [theme.accent, theme.accentSecondary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

                Image(systemName: theme.symbolName)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.82))
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 4) {
                Text("Spank")
                    .font(.spankTitle)
                    .foregroundStyle(.white)

                Text(viewModel.selectedMode.title)
                    .font(.spankCaption)
                    .foregroundStyle(
                        Color.white.opacity(SpankUI.Opacity.secondaryText)
                    )
            }

            Spacer(minLength: SpankUI.Layout.compactSpacing)

            Text(viewModel.isMonitoring ? "LIVE" : "PAUSED")
                .font(.spankMonoSmall)
                .foregroundStyle(
                    viewModel.isMonitoring
                    ? Color.black.opacity(0.82)
                    : Color.white.opacity(SpankUI.Opacity.strongText)
                )
                .padding(.horizontal, SpankUI.Layout.badgeHorizontalPadding)
                .padding(.vertical, SpankUI.Layout.badgeVerticalPadding)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            viewModel.isMonitoring
                            ? theme.accent
                            : Color.white.opacity(0.08)
                        )
                )
        }
    }

    private var motionAccessCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            Text(viewModel.helperRegistrationStatus.title)
                .font(.spankTitle)
                .foregroundStyle(.white)

            Text(viewModel.permissionSummary)
                .font(.spankCaption)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
                .fixedSize(horizontal: false, vertical: true)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: SpankUI.Layout.compactSpacing) {
                    enableMotionAccessButton
                    openSettingsButton
                }

                VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
                    enableMotionAccessButton
                    openSettingsButton
                }
            }
        }
        .spankInsetCard(theme: theme)
    }

    private var modeGrid: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            Text("Mode")
                .font(.spankEyebrow)
                .foregroundStyle(theme.accentSecondary)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: SpankUI.Layout.smallSpacing),
                    GridItem(.flexible(), spacing: SpankUI.Layout.smallSpacing)
                ],
                spacing: SpankUI.Layout.smallSpacing
            ) {
                ForEach(menuModes) { mode in
                    SpankMiniModeButton(
                        mode: mode,
                        isSelected: viewModel.selectedMode == mode
                    ) {
                        viewModel.selectMode(mode)
                    }
                }
            }
        }
    }

    private var customFolderCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            Text("Custom clips")
                .font(.spankTitle)
                .foregroundStyle(.white)

            Text(viewModel.customFolderDescription)
                .font(.spankMonoSmall)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
                .lineLimit(2)

            Button("Choose Folder") {
                viewModel.chooseCustomFolder()
            }
            .buttonStyle(.plain)
            .spankActionButton(theme: theme, variant: .secondary)
        }
        .spankInsetCard(theme: theme)
    }

    private var telemetryCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: SpankUI.Layout.smallSpacing) {
                Text(String(format: "%.3f", viewModel.telemetry.delta))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("g")
                    .font(.spankTitle)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))

                Spacer(minLength: SpankUI.Layout.compactSpacing)

                Text(viewModel.lastReportDescription)
                    .font(.spankMonoSmall)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.tertiaryText))
            }

            ProgressView(
                value: min(
                    max(viewModel.telemetry.delta / max(viewModel.minAmplitude, 0.001), 0),
                    1
                )
            )
            .progressViewStyle(.linear)
            .tint(theme.accent)

            SpankMetricRow(
                title: "Threshold",
                value: String(format: "%.2f g", viewModel.minAmplitude)
            )
            SpankMetricRow(
                title: "Cooldown",
                value: "\(Int(viewModel.cooldownMilliseconds)) ms"
            )
        }
        .spankInsetCard(theme: theme)
    }

    private var actionButtons: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: SpankUI.Layout.compactSpacing) {
                    monitorButton
                    testButton
                }

                VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
                    monitorButton
                    testButton
                }
            }

            Button("Open Window") {
                openWindow(id: SpankSceneIdentifier.mainWindow)
                NSApp.activate(ignoringOtherApps: true)
            }
            .buttonStyle(.plain)
            .spankActionButton(theme: theme, variant: .secondary)
        }
    }

    private var enableMotionAccessButton: some View {
        Button("Enable Motion Access") {
            viewModel.enableMotionAccess()
        }
        .buttonStyle(.plain)
        .spankActionButton(theme: theme, variant: .primary)
    }

    private var openSettingsButton: some View {
        Button("Open System Settings") {
            viewModel.openMotionAccessSettings()
        }
        .buttonStyle(.plain)
        .spankActionButton(theme: theme, variant: .secondary)
    }

    private var monitorButton: some View {
        Button(viewModel.isMonitoring ? "Stop Monitoring" : "Start Monitoring") {
            viewModel.toggleMonitoring()
        }
        .buttonStyle(.plain)
        .spankActionButton(theme: theme, variant: .primary)
    }

    private var testButton: some View {
        Button("Test Response") {
            viewModel.triggerTestResponse()
        }
        .buttonStyle(.plain)
        .spankActionButton(theme: theme, variant: .secondary)
    }
}

private struct SpankMiniModeButton: View {
    let mode: SpankMode
    let isSelected: Bool
    let action: () -> Void

    private var theme: SpankThemePalette {
        mode.themePalette
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: SpankUI.Layout.smallSpacing) {
                Image(systemName: theme.symbolName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(
                        isSelected
                        ? Color.black.opacity(0.82)
                        : theme.accentSecondary
                    )

                Text(mode.title)
                    .font(.spankCaption)
                    .foregroundStyle(
                        isSelected
                        ? Color.black.opacity(0.82)
                        : .white
                    )

                Spacer(minLength: 0)
            }
            .padding(.horizontal, SpankUI.Layout.badgeHorizontalPadding)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        isSelected
                        ? AnyShapeStyle(
                            LinearGradient(
                                colors: [theme.accent, theme.accentSecondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        : AnyShapeStyle(Color.white.opacity(0.07))
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isSelected
                        ? theme.accentHighlight.opacity(0.45)
                        : Color.white.opacity(0.08),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }
}
