//
//  ContentView.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var viewModel: SpankViewModel

    private var theme: SpankThemePalette {
        viewModel.selectedMode.themePalette
    }

    var body: some View {
        ZStack {
            SpankBackgroundView(theme: theme)

            ScrollView {
                VStack(
                    alignment: .leading,
                    spacing: SpankUI.Layout.sectionSpacing
                ) {
                    SpankHeaderView(viewModel: viewModel, theme: theme)
                    controlGrid
                    SpankEventLogView(viewModel: viewModel, theme: theme)
                }
                .padding(SpankUI.Layout.screenPadding)
                .frame(maxWidth: SpankUI.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .animation(.easeInOut(duration: 0.45), value: viewModel.selectedMode)
        .onAppear {
            viewModel.refreshHelperStatus()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            viewModel.refreshHelperStatus()
        }
    }

    private var controlGrid: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: SpankUI.Layout.panelSpacing) {
                SpankControlsPanel(viewModel: viewModel, theme: theme)
                    .frame(maxWidth: .infinity)

                SpankTelemetryPanel(viewModel: viewModel, theme: theme)
                    .frame(width: SpankUI.Layout.telemetryWidth)
            }

            VStack(alignment: .leading, spacing: SpankUI.Layout.panelSpacing) {
                SpankControlsPanel(viewModel: viewModel, theme: theme)
                SpankTelemetryPanel(viewModel: viewModel, theme: theme)
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView(viewModel: SpankViewModel())
            .frame(
                width: SpankUI.Layout.windowMinWidth,
                height: SpankUI.Layout.windowMinHeight
            )
    }
}
