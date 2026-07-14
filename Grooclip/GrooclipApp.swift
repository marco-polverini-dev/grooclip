//
//  GrooclipApp.swift
//  Grooclip
//
//  Created by Marco Polverini on 14/07/2026.
//

import SwiftUI

@main
struct GrooclipApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
