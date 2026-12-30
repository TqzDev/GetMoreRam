//
//  ContentView.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/14.
//

import SwiftUI
import UIKit

struct ModernTabHeader: View {
    let title: String
    let systemImage: String
    var trailingText: String? = nil

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3.weight(.bold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 44, height: 44)
                .background(Color.accentColor.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text(title)
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 8)

            if let trailingText {
                Text(trailingText)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Color.accentColor.opacity(0.10), in: Capsule())
            }
        }
        .padding(16)
        .frame(height: 76)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        .accessibilityElement(children: .combine)
    }
}

struct ModernSectionHeader: View {
    let title: String
    let actionTitle: String
    let systemImage: String
    var isBusy = false
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Button(action: action) {
                Group {
                    if isBusy {
                        ProgressView()
                    } else {
                        Label(actionTitle, systemImage: systemImage)
                    }
                }
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.accentColor.opacity(0.10), in: Capsule())
            }
            .disabled(isBusy)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 76)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }
}

struct ContentView: View {
    @StateObject private var appIDViewModel = AppIDViewModel()
    @StateObject private var loginViewModel = LoginViewModel.shared
    @AppStorage("appTheme") private var appTheme = "light"
    @AppStorage("appLanguage") private var appLanguage = "en"
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            AppIDView(viewModel: appIDViewModel)
                .tabItem {
                    Label("App IDs".loc, systemImage: "square.stack.3d.up.fill")
                }
                .tag(0)
            SettingsView(viewModel: loginViewModel)
                .tabItem {
                    Label("Settings".loc, systemImage: "gearshape.fill")
                }
                .tag(1)
            LogsView(loginViewModel: loginViewModel, appIDViewModel: appIDViewModel)
                .tabItem {
                    Label("Logs".loc, systemImage: "text.alignleft")
                }
                .tag(2)
        }

        // Recreate tab contents when the selected language changes so `.loc`
        // values in child views are recalculated from the updated setting.
        .id(appLanguage)
        .environmentObject(DataManager.shared.model)
        .preferredColorScheme(appTheme == "light" ? .light : .dark)
        .tint(.accentColor)
        .toolbarBackground(.visible, for: .tabBar)
        .accessibilityIdentifier("app-language-\(appLanguage)")
        .onAppear {
            if appTheme == "black" { appTheme = "dark" }
        }
        .task {
            if (DataManager.shared.model.session == nil || DataManager.shared.model.session?.isExpired == true),
               Keychain.shared.appleIDEmailAddress != nil,
               Keychain.shared.appleIDPassword != nil {
                selectedTab = 1
            }
            await loginViewModel.restoreLoginOnLaunch()
        }
        .alert("Sign-in status".loc, isPresented: Binding(
            get: { loginViewModel.launchLoginNotice != nil },
            set: { if !$0 { loginViewModel.launchLoginNotice = nil } }
        )) {
            Button("OK".loc) { loginViewModel.launchLoginNotice = nil }
        } message: {
            Text(loginViewModel.launchLoginNotice ?? "")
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
                Section {
                    ModernTabHeader(title: "Logs".loc, systemImage: "text.alignleft")
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                }
                Section {
                    ModernSectionHeader(
                        title: "Diagnostics".loc,
                        actionTitle: copied ? "Copied".loc : "Copy".loc,
                        systemImage: copied ? "checkmark" : "doc.on.doc"
                    ) {
                            UIPasteboard.general.string = diagnosticReport
                            copied = true
                            Task { @MainActor in
                                try? await Task.sleep(nanoseconds: 1_500_000_000)
                                copied = false
                            }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)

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
            .navigationTitle("")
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
