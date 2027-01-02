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
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"

    private var accentColor: Color {
        GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3.weight(.bold))
                .foregroundStyle(accentColor)
                .frame(width: 42, height: 42)
                .background(accentColor.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text(title)
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 8)

            if let trailingText {
                Text(trailingText)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(accentColor.opacity(0.10), in: Capsule())
            }
        }
        .padding(14)
        .frame(height: 70)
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

struct ContentView: View {
    @StateObject private var appIDViewModel = AppIDViewModel()
    @StateObject private var loginViewModel = LoginViewModel.shared
    @AppStorage("appTheme") private var appTheme = "light"
    @AppStorage("appLanguage") private var appLanguage = "en"
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"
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

        .environmentObject(DataManager.shared.model)
        .preferredColorScheme(appTheme == "light" ? .light : .dark)
        .tint(GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent)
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
        .task {
            await checkForUpdatesSilently()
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

    private func checkForUpdatesSilently() async {
        guard let url = URL(string: "https://api.github.com/repos/TqzDev/GetMoreRam/releases/latest") else { return }
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("GetMoreRam", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode),
                  let release = try? JSONDecoder().decode(LatestRelease.self, from: data) else { return }

            let latestVersion = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            guard let ipaURLString = release.assets.first(where: { $0.name == "GetMoreRam.ipa" })?.browserDownloadURL,
                  let ipaURL = URL(string: ipaURLString),
                  ipaURL.scheme == "https", ipaURL.host == "github.com",
                  let latest = versionComponents(latestVersion),
                  let current = versionComponents(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") else { return }

            UserDefaults.standard.set(latestVersion, forKey: "latestReleaseVersion")
            UserDefaults.standard.set(isVersion(latest, newerThan: current), forKey: "hasAvailableUpdate")
            UserDefaults.standard.set(ipaURL.absoluteString, forKey: "latestReleaseIPAURL")
        } catch {
            // Launch checks stay silent when the network is unavailable.
        }
    }

    private func versionComponents(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".")
        let values = parts.compactMap { Int($0) }
        return !parts.isEmpty && values.count == parts.count ? values : nil
    }

    private func isVersion(_ candidate: [Int], newerThan current: [Int]) -> Bool {
        for index in 0..<max(candidate.count, current.count) {
            let candidatePart = index < candidate.count ? candidate[index] : 0
            let currentPart = index < current.count ? current[index] : 0
            if candidatePart != currentPart { return candidatePart > currentPart }
        }
        return false
    }

    private struct LatestRelease: Decodable {
        let tagName: String
        let assets: [Asset]

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case assets
        }

        struct Asset: Decodable {
            let name: String
            let browserDownloadURL: String

            enum CodingKeys: String, CodingKey {
                case name
                case browserDownloadURL = "browser_download_url"
            }
        }
    }
}

private struct LogsView: View {
    @ObservedObject var loginViewModel: LoginViewModel
    @ObservedObject var appIDViewModel: AppIDViewModel
    @EnvironmentObject private var sharedModel: SharedModel
    @State private var copied = false

    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Get More Ram"
    }

    private var bundleID: String {
        Bundle.main.bundleIdentifier ?? "Unknown"
    }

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
            GMRPageContent {
                GMRSectionCard(title: "Account".loc, systemImage: "person.crop.circle") {
                    GMRValueRow(
                        title: "Team ID".loc,
                        value: sharedModel.team?.identifier ?? "Not signed in".loc,
                        monospaced: true
                    )
                    GMRValueRow(title: "Apple ID".loc, value: maskedAppleIDForDisplay, monospaced: true)
                }

                GMRSectionCard(title: "App IDs".loc, systemImage: "square.stack.3d.up") {
                    Text("\(appIDViewModel.appIDs.count)")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(appIDViewModel.appIDs.isEmpty
                         ? "(none loaded)".loc
                         : appIDViewModel.appIDs.map(\.bundleID).joined(separator: "\n"))
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                GMRSectionCard(title: "Diagnostics".loc, systemImage: "info.circle") {
                    GMRValueRow(title: "App:".loc, value: appName)
                    GMRValueRow(title: "Bundle ID".loc, value: bundleID, monospaced: true)
                    GMRValueRow(title: "iOS".loc, value: UIDevice.current.systemVersion, monospaced: true)
                }

                GMRSectionCard(title: "Anisette Server Settings".loc, systemImage: "server.rack") {
                    GMRValueRow(title: "Server URL".loc, value: sanitizedServerURL(sharedModel.anisetteServerURL), monospaced: true)
                    GMRValueRow(title: "Client Info".loc, value: sharedModel.anisetteClientInfo, monospaced: true)
                    GMRValueRow(title: "User Agent".loc, value: sharedModel.anisetteUA, monospaced: true)
                }

                GMRSectionCard(title: "Logs".loc, systemImage: "text.alignleft") {
                    Text(loginViewModel.logs.isEmpty ? "(no sign-in logs yet)".loc : loginViewModel.logs)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                GMRSectionCard(title: "App ID activity".loc, systemImage: "clock.arrow.circlepath") {
                    Text(appIDViewModel.logs.isEmpty ? "(no App ID activity yet)".loc : appIDViewModel.logs)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle("Logs".loc)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    copyButton
                }
            }
        }
    }

    private var maskedAppleIDForDisplay: String {
        if loginViewModel.appleID.isEmpty {
            return Keychain.shared.appleIDEmailAddress.map(maskAppleID) ?? "Not entered".loc
        }
        return maskAppleID(loginViewModel.appleID)
    }

    private var copyButton: some View {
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
        .font(.subheadline)
        .disabled(copied)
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
