//
//  ContentView.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/14.
//

import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var appIDViewModel = AppIDViewModel()
    @StateObject private var loginViewModel = LoginViewModel.shared
    @AppStorage("appTheme") private var appTheme = "light"
    @AppStorage("appLanguage") private var appLanguage = "en"

    var body: some View {
        TabView {
            AppIDView(viewModel: appIDViewModel)
                .tabItem {
                    Label("App IDs".loc, systemImage: "square.stack.3d.up.fill")
                }
            SettingsView(viewModel: loginViewModel)
                .tabItem {
                    Label("Settings".loc, systemImage: "gearshape.fill")
                }
            LogsView(loginViewModel: loginViewModel, appIDViewModel: appIDViewModel)
                .tabItem {
                    Label("Logs".loc, systemImage: "text.alignleft")
                }
        }

        .environmentObject(DataManager.shared.model)
        .preferredColorScheme(appTheme == "light" ? .light : .dark)
        .tint(.accentColor)
        .toolbarBackground(.visible, for: .tabBar)
        .accessibilityIdentifier("app-language-\(appLanguage)")
        .onAppear {
            if appTheme == "black" { appTheme = "dark" }
        }

    }
    
    func test() {
        
    }
}

private struct LogsView: View {
    @ObservedObject var loginViewModel: LoginViewModel
    @ObservedObject var appIDViewModel: AppIDViewModel
    @EnvironmentObject private var sharedModel: SharedModel
    @State private var copied = false

    private var diagnosticReport: String {
        let bundleID = Bundle.main.bundleIdentifier ?? "Unknown"
        let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Get More Ram"
        let maskedAppleID = loginViewModel.appleID.isEmpty
            ? (Keychain.shared.appleIDEmailAddress.map(maskAppleID) ?? "Not entered")
            : maskAppleID(loginViewModel.appleID)
        let appIDs = appIDViewModel.appIDs.map { "- \($0.bundleID)" }.joined(separator: "\n")

        return [
            "Get More Ram diagnostics".loc,
            "App:".loc + " \(appName)",
            "Bundle ID:".loc + " \(bundleID)",
            "iOS:".loc + " \(UIDevice.current.systemVersion)",
            "Apple ID:".loc + " \(maskedAppleID)",
            "Team ID:".loc + " \(sharedModel.team?.identifier ?? "Not signed in".loc)",
            "",
            "App IDs".loc + " (\(appIDViewModel.appIDs.count))",
            appIDs.isEmpty ? "(none loaded)".loc : appIDs,
            "",
            "Settings".loc,
            "Anisette server:".loc + " \(sanitizedServerURL(sharedModel.anisetteServerURL))",
            "Anisette client info:".loc + " \(sharedModel.anisetteClientInfo)",
            "Anisette user agent:".loc + " \(sharedModel.anisetteUA)",
            "GrandSlam app name:".loc + " \(appName)",
            "GrandSlam bundle ID:".loc + " \(bundleID)",
            "",
            "Logs".loc,
            loginViewModel.logs.isEmpty ? "(no sign-in logs yet)".loc : loginViewModel.logs,
            "App ID activity".loc,
            appIDViewModel.logs.isEmpty ? "(no App ID activity yet)".loc : appIDViewModel.logs
        ].joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Diagnostics".loc) {
                    Text(diagnosticReport)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Logs".loc)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIPasteboard.general.string = diagnosticReport
                        copied = true
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 1_500_000_000)
                            copied = false
                        }
                    } label: {
                        Label(copied ? "Copied".loc : "Copy".loc,
                              systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                }
            }
        }
    }

    private func maskAppleID(_ value: String) -> String {
        guard let separator = value.firstIndex(of: "@") else { return "•••" }
        let localPart = value[..<separator]
        let visiblePrefix = localPart.prefix(1)
        return "\(visiblePrefix)•••\(value[separator...])"
    }

    private func sanitizedServerURL(_ value: String) -> String {
        guard var components = URLComponents(string: value) else { return "Invalid URL" }
        components.user = nil
        components.password = nil
        components.query = nil
        components.fragment = nil
        return components.string ?? "Invalid URL"
    }
}

#Preview {
    ContentView()
}
