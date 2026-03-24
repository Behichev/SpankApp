//
//  SpankAppApp.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import SwiftUI

enum SpankSceneIdentifier {
    static let mainWindow = "main-window"
}

@main
struct SpankAppApp: App {
    @NSApplicationDelegateAdaptor(SpankDockMenuController.self)
    private var dockMenuController
    @StateObject private var viewModel = SpankViewModel()

    var body: some Scene {
        Window("Spank", id: SpankSceneIdentifier.mainWindow) {
            ContentView(viewModel: viewModel)
                .frame(
                    minWidth: SpankUI.Layout.windowMinWidth,
                    minHeight: SpankUI.Layout.windowMinHeight
                )
        }

        MenuBarExtra {
            SpankMenuBarView(viewModel: viewModel)
        } label: {
            Image(systemName: viewModel.isMonitoring ? "waveform.circle.fill" : "waveform.circle")
        }
        .menuBarExtraStyle(.window)
    }
}
