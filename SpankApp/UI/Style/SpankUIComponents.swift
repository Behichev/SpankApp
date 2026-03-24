//
//  SpankUIComponents.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

enum SpankActionButtonVariant {
    case primary
    case secondary
}

struct SpankSectionHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.smallSpacing) {
            Text(title)
                .font(.spankSectionTitle)
                .foregroundStyle(.white)

            Text(subtitle)
                .font(.spankBody)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
        }
    }
}

struct SpankTag: View {
    let title: String
    let theme: SpankThemePalette

    var body: some View {
        Text(title)
            .font(.spankMonoSmall)
            .foregroundStyle(theme.accentSecondary)
            .padding(.horizontal, SpankUI.Layout.badgeHorizontalPadding)
            .padding(.vertical, SpankUI.Layout.badgeVerticalPadding)
            .background(
                Capsule(style: .continuous)
                    .fill(theme.accent.opacity(0.14))
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(theme.accent.opacity(0.18), lineWidth: 1)
            }
    }
}

struct SpankStatusBadge: View {
    let text: String
    let isError: Bool

    var body: some View {
        Text(text)
            .font(.spankStatus)
            .foregroundStyle(.white)
            .padding(.horizontal, SpankUI.Layout.statusBadgeHorizontalPadding)
            .padding(.vertical, SpankUI.Layout.statusBadgeVerticalPadding)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        isError
                        ? Color.red.opacity(0.28)
                        : Color.green.opacity(0.2)
                    )
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        isError
                        ? Color.red.opacity(0.36)
                        : Color.green.opacity(0.26),
                        lineWidth: 1
                    )
            }
    }
}

struct SpankInfoCard: View {
    let title: String
    let message: String
    let theme: SpankThemePalette

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.smallSpacing) {
            Text(title)
                .font(.spankTitle)
                .foregroundStyle(.white)

            Text(message)
                .font(.spankBody)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
                .fixedSize(horizontal: false, vertical: true)
        }
        .spankInsetCard(theme: theme)
    }
}

struct SpankMetricRow: View {
    let title: String
    let value: String
    var valueColor: Color = .white

    var body: some View {
        HStack(spacing: SpankUI.Layout.compactSpacing) {
            Text(title)
                .font(.spankCaption)
                .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))

            Spacer(minLength: SpankUI.Layout.compactSpacing)

            Text(value)
                .font(.spankMono)
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct SpankControlSlider: View {
    let title: String
    let valueText: String
    let value: Binding<Double>
    let range: ClosedRange<Double>
    let theme: SpankThemePalette

    var body: some View {
        VStack(alignment: .leading, spacing: SpankUI.Layout.smallSpacing) {
            HStack(spacing: SpankUI.Layout.compactSpacing) {
                Text(title)
                    .font(.spankTitle)
                    .foregroundStyle(.white)

                Spacer(minLength: SpankUI.Layout.compactSpacing)

                Text(valueText)
                    .font(.spankMono)
                    .foregroundStyle(Color.white.opacity(SpankUI.Opacity.secondaryText))
            }

            Slider(value: value, in: range)
                .tint(theme.accent)
        }
    }
}

extension View {
    func spankPanel(theme: SpankThemePalette) -> some View {
        modifier(SpankPanelModifier(theme: theme))
    }

    func spankInsetCard(theme: SpankThemePalette) -> some View {
        modifier(SpankInsetCardModifier(theme: theme))
    }

    func spankActionButton(
        theme: SpankThemePalette,
        variant: SpankActionButtonVariant
    ) -> some View {
        modifier(SpankActionButtonModifier(theme: theme, variant: variant))
    }
}

private struct SpankPanelModifier: ViewModifier {
    let theme: SpankThemePalette

    func body(content: Content) -> some View {
        content
            .padding(SpankUI.Layout.panelPadding)
            .background {
                RoundedRectangle(
                    cornerRadius: SpankUI.CornerRadius.panel,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [
                            theme.surfaceTop,
                            theme.surfaceBottom
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(
                        cornerRadius: SpankUI.CornerRadius.panel,
                        style: .continuous
                    )
                    .fill(Color.white.opacity(0.03))
                }
                .overlay {
                    RoundedRectangle(
                        cornerRadius: SpankUI.CornerRadius.panel,
                        style: .continuous
                    )
                    .stroke(
                        Color.white.opacity(SpankUI.Opacity.stroke),
                        lineWidth: 1
                    )
                }
                .shadow(
                    color: theme.accent.opacity(SpankUI.Opacity.shadow),
                    radius: SpankUI.Shadow.radius,
                    x: 0,
                    y: SpankUI.Shadow.y
                )
            }
    }
}

private struct SpankInsetCardModifier: ViewModifier {
    let theme: SpankThemePalette

    func body(content: Content) -> some View {
        content
            .padding(SpankUI.Layout.cardPadding)
            .background {
                RoundedRectangle(
                    cornerRadius: SpankUI.CornerRadius.card,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [
                            theme.accent.opacity(0.12),
                            Color.white.opacity(SpankUI.Opacity.subtleFill)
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
                        Color.white.opacity(SpankUI.Opacity.stroke),
                        lineWidth: 1
                    )
                }
            }
    }
}

private struct SpankActionButtonModifier: ViewModifier {
    let theme: SpankThemePalette
    let variant: SpankActionButtonVariant

    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .foregroundStyle(titleColor)
            .padding(.horizontal, SpankUI.Layout.buttonHorizontalPadding)
            .padding(.vertical, SpankUI.Layout.buttonVerticalPadding)
            .background {
                Capsule(style: .continuous)
                    .fill(fillStyle)
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(strokeColor, lineWidth: 1)
                    }
            }
            .opacity(isEnabled ? 1 : 0.55)
    }

    private var fillStyle: AnyShapeStyle {
        switch variant {
        case .primary:
            return AnyShapeStyle(
                LinearGradient(
                    colors: [theme.accent, theme.accentSecondary],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        case .secondary:
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.1),
                        theme.accent.opacity(0.12)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }

    private var strokeColor: Color {
        switch variant {
        case .primary:
            return theme.accentHighlight.opacity(0.45)
        case .secondary:
            return Color.white.opacity(0.12)
        }
    }

    private var titleColor: Color {
        switch variant {
        case .primary:
            return Color.black.opacity(0.82)
        case .secondary:
            return .white
        }
    }
}
