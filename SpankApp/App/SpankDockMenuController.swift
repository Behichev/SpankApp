//
//  SpankDockMenuController.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import AppKit
import Combine
import Foundation

final class SpankModeSelectionController: ObservableObject {
    private enum Constants {
        static let selectedModeKey = "selected_spank_mode"
    }

    static let shared = SpankModeSelectionController()

    @Published private(set) var selectedMode: SpankMode

    private init(userDefaults: UserDefaults = .standard) {
        let rawValue = userDefaults.string(forKey: Constants.selectedModeKey)
        selectedMode = SpankMode(rawValue: rawValue ?? "") ?? .pain
    }

    func setSelectedMode(_ mode: SpankMode) {
        guard selectedMode != mode else {
            return
        }

        selectedMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Constants.selectedModeKey)
    }
}

final class SpankDockMenuController: NSObject, NSApplicationDelegate {
    private enum Constants {
        static let themeModes: [SpankMode] = [.pain, .sexy, .halo]
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        let themeRootItem = NSMenuItem(title: "Theme", action: nil, keyEquivalent: "")
        let themeMenu = NSMenu(title: "Theme")

        for mode in Constants.themeModes {
            let item = NSMenuItem(
                title: mode.title,
                action: #selector(selectTheme(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = mode.rawValue
            item.state = SpankModeSelectionController.shared.selectedMode == mode ? .on : .off
            themeMenu.addItem(item)
        }

        themeRootItem.submenu = themeMenu
        menu.addItem(themeRootItem)

        return menu
    }

    @objc
    private func selectTheme(_ sender: NSMenuItem) {
        guard
            let rawValue = sender.representedObject as? String,
            let mode = SpankMode(rawValue: rawValue)
        else {
            return
        }

        SpankModeSelectionController.shared.setSelectedMode(mode)
    }
}
