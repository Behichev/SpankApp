//
//  SpankBackgroundView.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct SpankBackgroundView: View {
    let theme: SpankThemePalette

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    theme.backgroundTop,
                    theme.backgroundMiddle,
                    theme.backgroundBottom
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(theme.glowLeading.opacity(0.34))
                .frame(
                    width: SpankUI.Layout.orbLeadingSize,
                    height: SpankUI.Layout.orbLeadingSize
                )
                .blur(radius: 120)
                .offset(
                    x: SpankUI.Layout.orbLeadingOffset.width,
                    y: SpankUI.Layout.orbLeadingOffset.height
                )

            Circle()
                .fill(theme.glowTrailing.opacity(0.26))
                .frame(
                    width: SpankUI.Layout.orbTrailingSize,
                    height: SpankUI.Layout.orbTrailingSize
                )
                .blur(radius: 140)
                .offset(
                    x: SpankUI.Layout.orbTrailingOffset.width,
                    y: SpankUI.Layout.orbTrailingOffset.height
                )

            LinearGradient(
                colors: [
                    Color.white.opacity(0.08),
                    Color.clear,
                    Color.black.opacity(0.22)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}
