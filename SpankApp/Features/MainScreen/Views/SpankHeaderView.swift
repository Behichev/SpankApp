//
//  SpankHeaderView.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankHeaderView: View {
    @ObservedObject var viewModel: SpankViewModel
    let theme: SpankThemePalette

    private let tags = [
        "Apple SPU HID",
        "SwiftUI",
        "Motion Helper"
    ]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: SpankUI.Layout.heroSpacing) {
                marketingCopy
                    .frame(maxWidth: .infinity, alignment: .leading)

                nowPlayingCard
                    .frame(width: SpankUI.Layout.heroCardWidth)
            }

            VStack(alignment: .leading, spacing: SpankUI.Layout.heroSpacing) {
                marketingCopy
                nowPlayingCard
            }
        }
    }

    private var marketingCopy: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.heroSpacing) {
            HStack(spacing: SpankUI.Layout.tagSpacing) {
                ForEach(tags, id: \.self) { tag in
                    SpankTag(title: tag, theme: theme)
                }
            }

            Text("Spank")
                .font(.spankHero)
                .foregroundStyle(.white)

            if viewModel.needsMotionAccessSetup {
                SpankInfoCard(
                    title: "Permission model",
                    message: "There is no TCC-style accelerometer prompt here. The app registers a privileged helper with macOS authorization so the user sees the standard trust flow instead of running the whole app as root.",
                    theme: theme
                )
            }
        }
    }

    private var nowPlayingCard: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.cardPadding) {
            HStack {
                VStack(alignment: .leading, spacing: SpankUI.Layout.microSpacing) {
                    Text(theme.curatorLabel.uppercased())
                        .font(.spankEyebrow)
                        .foregroundStyle(theme.accentSecondary)

                    Text(theme.mixTitle)
                        .font(
                            .system(
                                size: SpankUI.Typography.mixTitleSize,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(.white)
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

            HStack(alignment: .center, spacing: SpankUI.Layout.cardPadding) {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: SpankUI.CornerRadius.artwork,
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
                        .font(
                            .system(
                                size: SpankUI.Typography.artworkSymbolSize,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(Color.black.opacity(0.82))
                }
                .frame(
                    width: SpankUI.Layout.artworkSize,
                    height: SpankUI.Layout.artworkSize
                )

                VStack(alignment: .leading, spacing: SpankUI.Layout.smallSpacing) {
                    Text(viewModel.selectedMode.title)
                        .font(
                            .system(
                                size: SpankUI.Typography.mixModeTitleSize,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(.white)

                    Text(viewModel.selectedMode.subtitle)
                        .font(.spankBody)
                        .foregroundStyle(
                            Color.white.opacity(SpankUI.Opacity.secondaryText)
                        )

                    Text(theme.mixDescription)
                        .font(.spankCaption)
                        .foregroundStyle(
                            Color.white.opacity(SpankUI.Opacity.tertiaryText)
                        )
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(alignment: .leading, spacing: SpankUI.Layout.compactSpacing) {
                SpankStatusBadge(
                    text: viewModel.statusMessage,
                    isError: viewModel.statusIsError
                )

                Text(viewModel.permissionSummary)
                    .font(.spankMono)
                    .foregroundStyle(
                        Color.white.opacity(SpankUI.Opacity.secondaryText)
                    )
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .spankPanel(theme: theme)
    }
}
