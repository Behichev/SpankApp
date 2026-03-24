//
//  SpankControlsPanel.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankControlsPanel: View {
    @ObservedObject var viewModel: SpankViewModel
    let theme: SpankThemePalette

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.panelSpacing) {
            SpankSectionHeading(
                title: "Control Center",
                subtitle: "Pick a response pack, tune the detector and preview playback without leaving the main deck."
            )

            if viewModel.needsMotionAccessSetup {
                motionAccessCard
            }

            modeGrid

            if viewModel.selectedMode == .custom {
                customFolderCard
            }

            tuningCard
            actionRow

            if viewModel.needsMotionAccessSetup {
                Text(viewModel.helperActionHint)
                    .font(.spankMono)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.tertiaryText))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .spankPanel(theme: theme)
    }

    private var motionAccessCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: SpankUI.Layout.cardPadding) {
                    motionAccessCopy
                    Spacer(minLength: SpankUI.Layout.compactSpacing)
                    motionAccessButtons
                }

                VStack(alignment: .leading, spacing: SpankUI.Layout.cardPadding) {
                    motionAccessCopy
                    motionAccessButtons
                }
            }
        }
        .spankInsetCard(theme: theme)
    }

    private var motionAccessCopy: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.smallSpacing) {
            Text(viewModel.helperRegistrationStatus.title)
                .font(.spankTitle)
                .foregroundStyle(.white)

            Text(viewModel.permissionSummary)
                .font(.spankBody)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var motionAccessButtons: some View {
        VStack(alignment: .trailing, spacing: SpankUI.Layout.compactSpacing) {
            Button("Enable Motion Access") {
                viewModel.enableMotionAccess()
            }
            .buttonStyle(.plain)
            .spankActionButton(theme: theme, variant: .primary)

            Button("Open System Settings") {
                viewModel.openMotionAccessSettings()
            }
            .buttonStyle(.plain)
            .spankActionButton(theme: theme, variant: .secondary)
        }
    }

    private var modeGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(
                    .adaptive(minimum: SpankUI.Layout.controlTileMinWidth),
                    spacing: SpankUI.Layout.compactSpacing
                )
            ],
            spacing: SpankUI.Layout.compactSpacing
        ) {
            ForEach(SpankMode.allCases) { mode in
                SpankModeCard(
                    mode: mode,
                    isSelected: viewModel.selectedMode == mode
                ) {
                    viewModel.selectMode(mode)
                }
            }
        }
    }

    private var customFolderCard: some View {
        HStack(spacing: SpankUI.Layout.cardPadding) {
            VStack(alignment: .leading, spacing: SpankUI.Layout.smallSpacing) {
                Text("Custom clip folder")
                    .font(.spankTitle)
                    .foregroundStyle(.white)

                Text(viewModel.customFolderDescription)
                    .font(.spankMono)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
                    .lineLimit(2)
            }

            Spacer(minLength: SpankUI.Layout.compactSpacing)

            Button("Choose Folder") {
                viewModel.chooseCustomFolder()
            }
            .buttonStyle(.plain)
            .spankActionButton(theme: theme, variant: .primary)
        }
        .spankInsetCard(theme: theme)
    }

    private var tuningCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.largeSpacing) {
            SpankControlSlider(
                title: "Sensitivity threshold",
                valueText: String(format: "%.2f g", viewModel.minAmplitude),
                value: minAmplitudeBinding,
                range: 0.05...0.60,
                theme: theme
            )

            divider

            SpankControlSlider(
                title: "Cooldown",
                valueText: "\(Int(viewModel.cooldownMilliseconds)) ms",
                value: cooldownBinding,
                range: 150...1500,
                theme: theme
            )

            divider

            SpankControlSlider(
                title: "Playback speed",
                valueText: String(format: "%.2fx", viewModel.speed),
                value: speedBinding,
                range: 0.5...2.0,
                theme: theme
            )

            divider

            Toggle(isOn: volumeScalingBinding) {
                VStack(alignment: .leading, spacing: SpankUI.Layout.microSpacing) {
                    Text("Scale response volume by impact")
                        .font(.spankTitle)
                        .foregroundStyle(.white)

                    Text("Harder slaps push louder playback.")
                        .font(.spankCaption)
                        .foregroundStyle(
                            Color.white.opacity(SpankUI.Opacity.secondaryText)
                        )
                }
            }
            .toggleStyle(.switch)
            .tint(theme.accent)
        }
        .spankInsetCard(theme: theme)
    }

    private var actionRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: SpankUI.Layout.compactSpacing) {
                monitoringButton
                testResponseButton
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
                monitoringButton
                testResponseButton
            }
        }
    }

    private var monitoringButton: some View {
        Button {
            viewModel.toggleMonitoring()
        } label: {
            Label(
                viewModel.isMonitoring ? "Stop monitoring" : "Start monitoring",
                systemImage: viewModel.isMonitoring ? "stop.fill" : "bolt.fill"
            )
            .font(.spankTitle)
        }
        .buttonStyle(.plain)
        .spankActionButton(theme: theme, variant: .primary)
    }

    private var testResponseButton: some View {
        Button {
            viewModel.triggerTestResponse()
        } label: {
            Label("Test response", systemImage: "waveform")
                .font(.spankTitle)
        }
        .buttonStyle(.plain)
        .spankActionButton(theme: theme, variant: .secondary)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: SpankUI.Layout.dividerHeight)
    }

    private var minAmplitudeBinding: Binding<Double> {
        Binding(
            get: { viewModel.minAmplitude },
            set: viewModel.updateMinAmplitude
        )
    }

    private var cooldownBinding: Binding<Double> {
        Binding(
            get: { viewModel.cooldownMilliseconds },
            set: viewModel.updateCooldownMilliseconds
        )
    }

    private var speedBinding: Binding<Double> {
        Binding(
            get: { viewModel.speed },
            set: viewModel.updatePlaybackSpeed
        )
    }

    private var volumeScalingBinding: Binding<Bool> {
        Binding(
            get: { viewModel.volumeScaling },
            set: viewModel.setVolumeScaling
        )
    }
}

private struct SpankModeCard: View {
    let mode: SpankMode
    let isSelected: Bool
    let onSelect: () -> Void

    private var modeTheme: SpankThemePalette {
        mode.themePalette
    }

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
                HStack {
                    ZStack {
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                        .fill(
                            LinearGradient(
                                colors: [modeTheme.accent, modeTheme.accentSecondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                        Image(systemName: modeTheme.symbolName)
                            .font(
                                .system(
                                    size: SpankUI.Typography.modeCardSymbolSize,
                                    weight: .semibold
                                )
                            )
                            .foregroundStyle(Color.black.opacity(0.82))
                    }
                    .frame(
                        width: SpankUI.Layout.modeCardArtworkSize,
                        height: SpankUI.Layout.modeCardArtworkSize
                    )

                    Spacer(minLength: SpankUI.Layout.compactSpacing)

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(
                            .system(
                                size: SpankUI.Typography.modeCardSelectionSize,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(
                            isSelected
                            ? modeTheme.accentSecondary
                            : Color.white.opacity(0.22)
                        )
                }

                Text(mode.title)
                    .font(.spankTitle)
                    .foregroundStyle(.white)

                Text(mode.subtitle)
                    .font(.spankCaption)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(SpankUI.Layout.cardPadding)
            .background(background)
        }
        .buttonStyle(.plain)
    }

    private var background: some View {
        RoundedRectangle(
            cornerRadius: SpankUI.CornerRadius.card,
            style: .continuous
        )
        .fill(
            LinearGradient(
                colors: [
                    isSelected
                    ? modeTheme.accent.opacity(0.28)
                    : Color.white.opacity(0.08),
                    isSelected
                    ? modeTheme.accentSecondary.opacity(0.16)
                    : Color.white.opacity(0.04)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: SpankUI.CornerRadius.card,
                style: .continuous
            )
            .stroke(
                isSelected
                ? modeTheme.accent.opacity(0.6)
                : Color.white.opacity(0.08),
                lineWidth: 1
            )
        }
    }
}
