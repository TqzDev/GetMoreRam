//
//  SettingsView.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/14.
//

import SwiftUI
import UniformTypeIdentifiers
import SideSign

private struct SettingsCardHeader: View {
    let title: String
    let systemImage: String
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"

    private var accentColor: Color {
        GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(accentColor)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
    }
}

private struct AccentColorOption: Identifiable {
    let hex: String

    var id: String { hex }
}

private enum AccentColorPalette {
    static let options = [
        AccentColorOption(hex: "#607D94"),
        AccentColorOption(hex: "#3E6B8A"),
        AccentColorOption(hex: "#3F7D8A"),
        AccentColorOption(hex: "#487C70"),
        AccentColorOption(hex: "#4F7954"),
        AccentColorOption(hex: "#4F6A9B"),
        AccentColorOption(hex: "#7A6289"),
        AccentColorOption(hex: "#9B5D70"),
        AccentColorOption(hex: "#A66A45"),
        AccentColorOption(hex: "#8E7139"),
        AccentColorOption(hex: "#58636D"),
        AccentColorOption(hex: "#74675E")
    ]
}

private struct SettingsSectionSpacing: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.listSectionSpacing(24)
        } else {
            content
        }
    }
}

private struct AnisetteServerCatalog: Decodable {
    let servers: [AnisetteServer]
}

private struct AnisetteServer: Decodable, Identifiable {
    let name: String
    let address: String
    let kind: Int

    var id: String { address }
}

private enum AnisetteSettingsError: LocalizedError {
    case invalidCatalogURL
    case catalogRequestFailed(Int)
    case emptyCatalog

    var errorDescription: String? {
        switch self {
        case .invalidCatalogURL:
            return "The official server list URL is invalid.".loc
        case .catalogRequestFailed(let status):
            return String(format: "Unable to load server list (HTTP %d).".loc, status)
        case .emptyCatalog:
            return "The server list has no usable HTTPS servers.".loc
        }
    }
}

struct SettingsView: View {

    @State var email = ""
    @State var teamId = ""
    @StateObject var viewModel : LoginViewModel
    @EnvironmentObject private var sharedModel : SharedModel
    @AppStorage("appTheme") private var appTheme = "light"
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"
    @State private var isAccentPaletteExpanded = false
    @AppStorage("appLanguage") private var appLanguage = "en"
    @AppStorage("AnisetteConfigMode") private var anisetteConfigMode = "serverList"
    @AppStorage("AnisetteSerialMode") private var anisetteSerialMode = "auto"
    @AppStorage("latestReleaseVersion") private var cachedLatestReleaseVersion = ""
    @AppStorage("hasAvailableUpdate") private var cachedUpdateAvailable = false
    @AppStorage("latestReleaseIPAURL") private var cachedLatestIPAURLString = ""
    
    @State private var errorShow = false
    @State private var errorInfo = ""
    @State private var cleanupConfirmation = false
    @State private var importResultShow = false
    @State private var importResultInfo = ""
    @State private var isImportingSideStoreAccount = false
    @State private var sideStoreFilePasswordShow = false
    @State private var sideStoreFilePassword = ""
    @State private var pendingSideStoreAccountData: Data?
    @State private var isCheckingForUpdates = false
    @State private var updateMessage = ""
    @State private var latestIPAURL: URL?
    @State private var updateAvailable = false
    @State private var anisetteServers: [AnisetteServer] = []
    @State private var isLoadingAnisetteServers = false
    @Environment(\.openURL) private var openURL

    private var accentColor: Color {
        GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent
    }

    private var cachedLatestIPAURL: URL? {
        guard let url = URL(string: cachedLatestIPAURLString),
              url.scheme == "https", url.host == "github.com" else { return nil }
        return url
    }


    var body: some View {
        NavigationStack {
            GMRPageContent {
                GMRSectionCard(title: "Account".loc, systemImage: "person.crop.circle") {
                    if sharedModel.isLogin {
                        GMRValueRow(title: "Email".loc, value: email)
                        Divider().overlay(GMRDesign.separator)
                        GMRValueRow(title: "Team ID".loc, value: teamId, monospaced: true)
                    } else {
                        Button {
                            viewModel.loginModalShow = true
                        } label: {
                            Label("Sign in".loc, systemImage: "person.crop.circle.fill")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accentColor)

                        Button {
                            isImportingSideStoreAccount = true
                        } label: {
                            Label("Import SideStore Account".loc, systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .tint(accentColor)
                        .disabled(viewModel.isLoginInProgress)

                        Text("If you use SideStore and are already signed in, please also try exporting SideStore Account from SideStore settings and import it here to sign in. SideStore 0.6.4+ required.".loc)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                GMRSectionCard(title: "Appearance".loc, systemImage: "circle.lefthalf.filled") {
                    settingsPickerRow(title: "Theme".loc, selection: $appTheme) {
                        Text("Light".loc).tag("light")
                        Text("Dark".loc).tag("dark")
                    }
                    Divider().overlay(GMRDesign.separator)
                    VStack(alignment: .leading, spacing: GMRDesign.Space.small) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isAccentPaletteExpanded.toggle()
                            }
                        } label: {
                            HStack(spacing: GMRDesign.Space.small) {
                                Text("Accent Color".loc)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                Spacer(minLength: GMRDesign.Space.small)
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(accentColor)
                                    .frame(width: 22, height: 22)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                                    }
                                Text(appAccentColorHex.uppercased())
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                Image(systemName: "chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .rotationEffect(.degrees(isAccentPaletteExpanded ? 180 : 0))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(isAccentPaletteExpanded ? "Hide color choices".loc : "Show color choices".loc)

                        if isAccentPaletteExpanded {
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: GMRDesign.Space.small), count: 4),
                                spacing: GMRDesign.Space.medium
                            ) {
                                ForEach(AccentColorPalette.options) { option in
                                    accentColorButton(option)
                                }
                            }
                        }
                    }
                    Divider().overlay(GMRDesign.separator)
                    settingsPickerRow(title: "Language".loc, selection: $appLanguage) {
                        Text("English".loc).tag("en")
                        Text("Thai".loc).tag("th")
                    }
                }

                GMRSectionCard {
                    HStack(spacing: GMRDesign.Space.small) {
                        Image(systemName: "server.rack")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(accentColor)
                            .frame(width: 24, height: 24)
                        Text("Anisette Server Settings".loc)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        Button {
                            if anisetteConfigMode == "serverList" {
                                Task { await refreshAnisetteServerCatalog() }
                            } else {
                                Task { await fetchClientInfo() }
                            }
                        } label: {
                            Group {
                                if isLoadingAnisetteServers {
                                    ProgressView()
                                } else {
                                    Image(systemName: anisetteConfigMode == "serverList" ? "arrow.clockwise" : "arrow.down.circle")
                                }
                            }
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.bordered)
                        .tint(accentColor)
                        .disabled(isLoadingAnisetteServers)
                        .accessibilityLabel((anisetteConfigMode == "serverList" ? "Refresh" : "Fetch").loc)
                    }
                    Picker("Configuration Mode".loc, selection: $anisetteConfigMode) {
                        Text("Server List".loc).tag("serverList")
                        Text("Custom".loc).tag("custom")
                    }
                    .pickerStyle(.segmented)
                    .tint(accentColor)

                    if anisetteConfigMode == "serverList" {
                        if anisetteServers.isEmpty {
                            Label("No servers are loaded. Refresh the list to try again.".loc,
                                  systemImage: "exclamationmark.circle")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Picker("Server".loc, selection: Binding(
                                get: { sharedModel.anisetteServerURL },
                                set: { newAddress in
                                    sharedModel.anisetteServerURL = newAddress
                                    Task { await fetchClientInfo(from: newAddress, expectedMode: "serverList") }
                                }
                            )) {
                                ForEach(anisetteServers) { server in
                                    Text(server.name).tag(server.address)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(accentColor)
                        }

                        GMRValueRow(title: "Server URL".loc, value: sharedModel.anisetteServerURL, monospaced: true)
                        GMRValueRow(title: "Client Info".loc, value: sharedModel.anisetteClientInfo, monospaced: true)
                        GMRValueRow(title: "User Agent".loc, value: sharedModel.anisetteUA, monospaced: true)
                    } else {
                        headerFieldRow(title: "Server URL".loc, headerKey: "", text: $sharedModel.anisetteServerURL, placeholder: "https://....")
                        headerFieldRow(title: "Client Info".loc, headerKey: "", text: $sharedModel.anisetteClientInfo, placeholder: "<MacBookPro> ...", isMultiline: true)
                        headerFieldRow(title: "User Agent".loc, headerKey: "", text: $sharedModel.anisetteUA, placeholder: "akd/1.0 ...", isMultiline: true)
                    }

                }

                GMRSectionCard(title: "Serial Number".loc, systemImage: "number") {
                    settingsPickerRow(title: "Mode".loc, selection: $anisetteSerialMode) {
                        Text("Auto".loc).tag("auto")
                        Text("Custom".loc).tag("manual")
                    }
                    headerFieldRow(
                        title: "Serial Number".loc,
                        headerKey: "X-Apple-I-SRL-NO",
                        text: Binding(
                            get: { anisetteSerialMode == "auto" ? sharedModel.resolvedAnisetteSerialNumber : sharedModel.anisetteSerialNumber },
                            set: { if anisetteSerialMode == "manual" { sharedModel.anisetteSerialNumber = $0 } }
                        ),
                        placeholder: "Serial Number".loc,
                        autocapitalization: .allCharacters
                    )
                    .onChange(of: sharedModel.anisetteSerialNumber) { newValue in
                        guard anisetteSerialMode == "manual" else { return }
                        let filtered = String(newValue.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(10))
                        if filtered != newValue { sharedModel.anisetteSerialNumber = filtered }
                    }
                    .disabled(anisetteSerialMode == "auto")
                }

                GMRSectionCard(title: "App Updates".loc, systemImage: "arrow.down.app.fill") {
                    GMRValueRow(title: "Installed version".loc, value: installedVersion, monospaced: true)
                    Button {
                        Task { await checkForUpdates() }
                    } label: {
                        HStack {
                            if isCheckingForUpdates {
                                ProgressView()
                                    .tint(accentColor)
                            }
                            Text("Check for Updates".loc)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.clockwise")
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .tint(accentColor)
                    .disabled(isCheckingForUpdates)

                    if !updateMessage.isEmpty {
                        Text(updateMessage)
                            .font(.subheadline)
                            .foregroundStyle(updateAvailable ? accentColor : Color.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if cachedUpdateAvailable, !cachedLatestReleaseVersion.isEmpty {
                        Text("Update available: %@".loc.replacingOccurrences(of: "%@", with: cachedLatestReleaseVersion))
                            .font(.subheadline)
                            .foregroundStyle(accentColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if (updateMessage.isEmpty ? cachedUpdateAvailable : updateAvailable),
                       let downloadURL = (updateMessage.isEmpty ? cachedLatestIPAURL : latestIPAURL) {
                        Button {
                            openURL(downloadURL)
                        } label: {
                            Label("Download Update".loc, systemImage: "arrow.down.to.line")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accentColor)
                    }
                }

                GMRSectionCard(title: "Maintenance".loc, systemImage: "wrench.and.screwdriver") {
                    Button(role: .destructive) {
                        cleanupConfirmation = true
                    } label: {
                        Label("Clean Up Keychain".loc, systemImage: "trash")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .navigationTitle("Settings".loc)
            .navigationBarTitleDisplayMode(.large)
            .scrollDismissesKeyboard(.immediately)
            .alert("Clean Up Keychain".loc, isPresented: $cleanupConfirmation) {
                Button("Cancel".loc, role: .cancel) { }
                Button("Clean Up Keychain".loc, role: .destructive) {
                    cleanUp()
                }
            } message: {
                Text("This will clear app data except Serial Number and Apple ID credentials, then close the app.".loc)
            }
            .alert("Error".loc, isPresented: $errorShow) {
                Button("OK".loc) { }
            } message: {
                Text(errorInfo)
            }
            .alert("SideStore Account".loc, isPresented: $importResultShow) {
                Button("OK".loc) { }
            } message: {
                Text(importResultInfo)
            }
            .alert("File Password".loc, isPresented: $sideStoreFilePasswordShow) {
                SecureField("Password", text: $sideStoreFilePassword)
                Button("Import".loc) {
                    importEncryptedSideStoreAccount()
                }
                Button("Cancel".loc, role: .cancel) {
                    cancelSideStoreFilePassword()
                }
            } message: {
                Text(encryptedSideStorePasswordMessage)
            }
            .fileImporter(
                isPresented: $isImportingSideStoreAccount,
                allowedContentTypes: [.sideStoreConfiguration, .json, .data],
                allowsMultipleSelection: false
            ) { result in
                importSideStoreAccount(result)
            }
            .sheet(isPresented: $viewModel.loginModalShow, onDismiss: {
                viewModel.cancelAuthentication()
            }) {
                loginModal
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $viewModel.teamSelectionShow) {
                teamSelectionView
            }
            .onAppear {
                if appTheme == "black" { appTheme = "dark" }
                if !AccentColorPalette.options.contains(where: {
                    $0.hex.caseInsensitiveCompare(appAccentColorHex) == .orderedSame
                }) {
                    appAccentColorHex = "#607D94"
                }
                email = sharedModel.account?.appleID ?? Keychain.shared.appleIDEmailAddress ?? ""
                teamId = sharedModel.team?.identifier ?? ""
                if anisetteConfigMode == "serverList" {
                    Task { await refreshAnisetteServerCatalog() }
                }
            }
            .onChange(of: anisetteConfigMode) { newMode in
                if newMode == "serverList" {
                    Task { await refreshAnisetteServerCatalog() }
                }
            }
        }
    }

    private var debuggingLines: [String] {
        viewModel.logs.split(whereSeparator: \.isNewline).map(String.init)
    }

    private var encryptedSideStorePasswordMessage: String {
        "This SideStore account file is encrypted. Enter the file password you chose while exporting it from SideStore.".loc
    }

    private func accentColorButton(_ option: AccentColorOption) -> some View {
        let isSelected = appAccentColorHex.caseInsensitiveCompare(option.hex) == .orderedSame

        return Button {
            appAccentColorHex = option.hex
            withAnimation(.easeInOut(duration: 0.2)) {
                isAccentPaletteExpanded = false
            }
        } label: {
            VStack(spacing: GMRDesign.Space.xSmall) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(GMRDesign.color(hex: option.hex) ?? accentColor)
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(isSelected ? Color.primary.opacity(0.8) : GMRDesign.separator,
                                          lineWidth: isSelected ? 2 : 1)
                    }
                Text(option.hex)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Accent Color".loc + " " + option.hex)
        .accessibilityValue(isSelected ? "Selected".loc : "")
    }

    private func settingsPickerRow<SelectionValue: Hashable, PickerContent: View>(
        title: String,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> PickerContent
    ) -> some View {
        HStack {
            Text(title)
                .font(.body)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Picker(title, selection: selection, content: content)
                .pickerStyle(.menu)
                .tint(accentColor)
        }
        .frame(minHeight: 44)
    }
    private var installedVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }

    private var installedMarketingVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }

    private func checkForUpdates() async {
        guard let url = URL(string: "https://api.github.com/repos/TqzDev/GetMoreRam/releases/latest") else { return }
        isCheckingForUpdates = true
        updateMessage = ""
        latestIPAURL = nil
        updateAvailable = false
        defer { isCheckingForUpdates = false }

        do {
            var request = URLRequest(url: url)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("GetMoreRam", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else {
                throw UpdateCheckError.invalidResponse
            }

            let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
            let releaseVersion = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            guard let ipaURL = release.assets.first(where: { $0.name == "GetMoreRam.ipa" })?.browserDownloadURL,
                  let parsedIPAURL = URL(string: ipaURL),
                  parsedIPAURL.scheme == "https", parsedIPAURL.host == "github.com",
                  let current = versionComponents(installedMarketingVersion),
                  let latest = versionComponents(releaseVersion) else {
                throw UpdateCheckError.releaseDataMissing
            }

            latestIPAURL = parsedIPAURL
            updateAvailable = isVersion(latest, newerThan: current)
            updateMessage = updateAvailable
                ? "Update available: %@".loc.replacingOccurrences(of: "%@", with: releaseVersion)
                : "No newer release available. Latest version: %@".loc.replacingOccurrences(of: "%@", with: releaseVersion)
        } catch {
            updateMessage = "Unable to check for updates: %@".loc.replacingOccurrences(of: "%@", with: error.localizedDescription)
        }
    }

    private func versionComponents(_ version: String) -> [Int]? {
        let components = version.split(separator: ".").compactMap { Int($0) }
        return components.count == version.split(separator: ".").count ? components : nil
    }

    private func isVersion(_ candidate: [Int], newerThan current: [Int]) -> Bool {
        for index in 0..<max(candidate.count, current.count) {
            let candidatePart = index < candidate.count ? candidate[index] : 0
            let currentPart = index < current.count ? current[index] : 0
            if candidatePart != currentPart { return candidatePart > currentPart }
        }
        return false
    }

    private struct GitHubRelease: Decodable {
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

    private enum UpdateCheckError: LocalizedError {
        case invalidResponse
        case releaseDataMissing

        var errorDescription: String? {
            switch self {
            case .invalidResponse:
                return "GitHub returned an invalid response."
            case .releaseDataMissing:
                return "The latest release does not contain a valid version and GetMoreRam.ipa file."
            }
        }
    }

    var loginModal: some View {
        NavigationStack {
            VStack(spacing: GMRDesign.Space.medium) {
                GMRSectionCard(title: "Account".loc, systemImage: "person.crop.circle") {
                    TextField("Apple ID".loc, text: $viewModel.appleID)
                        .textContentType(.username)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .disabled(viewModel.isLoginInProgress)
                        .padding(.vertical, 4)

                    SecureField("Password".loc, text: $viewModel.password)
                        .textContentType(.password)
                        .disabled(viewModel.isLoginInProgress)
                        .padding(.vertical, 4)

                    if !viewModel.needVerificationCode {
                        Button {
                            Task { await loginButtonClicked() }
                        } label: {
                            HStack {
                                if viewModel.isLoginInProgress {
                                    ProgressView().tint(.white)
                                }
                                Text("Continue".loc)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accentColor)
                        .disabled(continueButtonDisabled)
                    }
                }

                if viewModel.needVerificationCode {
                    GMRSectionCard(title: "Verification Code".loc, systemImage: "number") {
                        TextField("Verification Code".loc, text: $viewModel.verificationCode)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .disabled(viewModel.isVerificationCodeSubmitting)
                            .padding(.vertical, 4)

                        Button {
                            Task { await loginButtonClicked() }
                        } label: {
                            HStack {
                                if viewModel.isVerificationCodeSubmitting {
                                    ProgressView().tint(.white)
                                }
                                Text("Continue".loc)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accentColor)
                        .disabled(continueButtonDisabled)
                    }
                }

                GMRSectionCard(title: "Debugging".loc, systemImage: "ladybug") {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: GMRDesign.Space.small) {
                                if debuggingLines.isEmpty {
                                    Text("(no sign-in logs yet)".loc)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                } else {
                                    ForEach(Array(debuggingLines.enumerated()), id: \.offset) { item in
                                        Text(item.element)
                                            .font(.system(.footnote, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                            .textSelection(.enabled)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .id(item.offset)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, GMRDesign.Space.xSmall)
                        }
                        .scrollIndicators(.hidden)
                        .frame(maxHeight: .infinity)
                        .onAppear { scrollDebuggingToLatest(using: proxy) }
                        .onChange(of: viewModel.logs) { _ in
                            scrollDebuggingToLatest(using: proxy)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, GMRDesign.Space.screen)
            .padding(.top, GMRDesign.Space.small)
            .padding(.bottom, GMRDesign.Space.small)
            .navigationTitle("Sign in".loc)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel".loc, role: .cancel) {
                        viewModel.cancelAuthentication()
                        viewModel.loginModalShow = false
                    }
                }
            }
        }
        .onAppear {
            if let email = Keychain.shared.appleIDEmailAddress, let password = Keychain.shared.appleIDPassword {
                viewModel.appleID = email
                viewModel.password = password
            }
        }
    }

    private func scrollDebuggingToLatest(using proxy: ScrollViewProxy) {
        guard !debuggingLines.isEmpty else { return }
        DispatchQueue.main.async {
            proxy.scrollTo(debuggingLines.count - 1, anchor: .bottom)
        }
    }

    var teamSelectionView: some View {
        NavigationStack {
            List {
                ForEach(Array(viewModel.availableTeams.enumerated()), id: \.offset) { _, team in
                    Button {
                        selectTeam(team)
                    } label: {
                        HStack(spacing: GMRDesign.Space.medium) {
                            Image(systemName: "person.3.sequence.fill")
                                .font(.title3)
                                .foregroundStyle(accentColor)
                                .frame(width: 44, height: 44)
                                .background(accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                            VStack(alignment: .leading, spacing: GMRDesign.Space.xSmall) {
                                Text(team.name)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("\(team.identifier) / \(teamTypeDescription(team.type))")
                                    .font(.footnote.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, GMRDesign.Space.small)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(GMRDesign.surface)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(GMRDesign.background)
            .navigationTitle("Choose Team".loc)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel".loc, role: .cancel) {
                        cancelTeamSelection()
                    }
                }
            }
        }
    }
    // stolen from sidestore
    private func headerFieldRow(
        title: String,
        headerKey: String,
        text: Binding<String>,
        placeholder: String,
        isMultiline: Bool = false,
        autocapitalization: UITextAutocapitalizationType = .none
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                if !headerKey.isEmpty {
                    Text(headerKey)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            
            if isMultiline {
                #if !os(tvOS)
                TextEditor(text: text)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.primary)
                    .frame(minHeight: 72)
                    .padding(GMRDesign.Space.small)
                    .scrollContentBackground(.hidden)
                    .background(GMRDesign.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                #else
                TextField(placeholder, text: text)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.primary)
                    .padding(GMRDesign.Space.small)
                    .background(GMRDesign.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                #endif
            } else {
                TextField(placeholder, text: text)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.primary)
                    .textInputAutocapitalization(autocapitalization == .none ? .never : .sentences)
                    .autocorrectionDisabled()
                    .padding(GMRDesign.Space.small)
                    .frame(minHeight: 44)
                    .background(GMRDesign.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private func headerValueRow(title: String, value: String) -> some View {
        GMRValueRow(title: title, value: value, monospaced: true)
    }

    private func refreshAnisetteServerCatalog() async {
        guard !isLoadingAnisetteServers else { return }
        guard anisetteConfigMode == "serverList" else { return }
        isLoadingAnisetteServers = true
        defer { isLoadingAnisetteServers = false }

        do {
            guard let url = URL(string: "https://raw.githubusercontent.com/SideStore/anisette-servers/main/servers.json") else {
                throw AnisetteSettingsError.invalidCatalogURL
            }
            var request = URLRequest(url: url)
            request.timeoutInterval = 20
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? -1
                throw AnisetteSettingsError.catalogRequestFailed(status)
            }

            let catalog = try JSONDecoder().decode(AnisetteServerCatalog.self, from: data)
            let secureServers = catalog.servers.filter { server in
                guard let serverURL = URL(string: server.address),
                      serverURL.host != nil,
                      serverURL.scheme?.lowercased() == "https" else { return false }
                return !server.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            guard !secureServers.isEmpty else { throw AnisetteSettingsError.emptyCatalog }
            guard anisetteConfigMode == "serverList" else { return }

            anisetteServers = secureServers
            if !secureServers.contains(where: { $0.address == sharedModel.anisetteServerURL }) {
                sharedModel.anisetteServerURL = secureServers.first?.address ?? sharedModel.anisetteServerURL
            }
            await fetchClientInfo(from: sharedModel.anisetteServerURL, expectedMode: "serverList")
        } catch {
            guard anisetteConfigMode == "serverList" else { return }
            errorInfo = error.localizedDescription
            errorShow = true
        }
    }
    
    func loginButtonClicked() async {
        do {
            if viewModel.needVerificationCode {
                viewModel.submitVerificationCode()
                return
            }
            
            let result = try await viewModel.authenticate()
            if result {
                await MainActor.run {
                    viewModel.loginModalShow = false
                    email = sharedModel.account!.appleID
                    teamId = ""
                }

                if viewModel.availableTeams.count == 1,
                   let team = viewModel.availableTeams.first {
                    await MainActor.run {
                        selectTeam(team)
                    }
                } else {
                    try? await Task.sleep(nanoseconds: 300_000_000)
                    await MainActor.run {
                        viewModel.teamSelectionShow = true
                    }
                }
            }
            
        } catch is CancellationError {
            return
        } catch {
            errorInfo = error.detailedDescription
            errorShow = true
        }
    }

    private var continueButtonDisabled: Bool {
        if viewModel.needVerificationCode {
            return viewModel.isVerificationCodeSubmitting ||
                viewModel.verificationCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        return viewModel.isLoginInProgress
    }
    
    func cleanUp() {
        if !viewModel.appleID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Keychain.shared.appleIDEmailAddress = viewModel.appleID.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !viewModel.password.isEmpty {
            Keychain.shared.appleIDPassword = viewModel.password
        }
        Keychain.shared.adiPb = nil
        Keychain.shared.identifier = nil
        sharedModel.session = nil
        sharedModel.account = nil
        sharedModel.team = nil
        sharedModel.isLogin = false
        viewModel.availableTeams = []
        viewModel.teamSelectionShow = false
        email = ""
        teamId = ""
        Keychain.shared.resetPreservingAppleCredentials()
        fatalError("Clean Up Keychain requested; app is terminating after cleanup.")
    }
    
    func importSideStoreAccount(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else {
                throw "No file selected."
            }

            let didStartAccessing = url.startAccessingSecurityScopedResource()
            defer {
                if didStartAccessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let data = try Data(contentsOf: url)

            // Newer SideStore versions export an encrypted .sideconf file, older ones plain JSON.
            guard !SideStoreAccountImporter.requiresPassword(for: data) else {
                pendingSideStoreAccountData = data
                sideStoreFilePassword = ""
                // Give the document picker time to dismiss before presenting the alert.
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 300_000_000)
                    sideStoreFilePasswordShow = true
                }
                return
            }

            let account = try SideStoreAccountImporter.importAccount(from: data)
            applyImportedSideStoreAccount(account)
        } catch {
            errorInfo = error.detailedDescription
            errorShow = true
        }
    }

    func importEncryptedSideStoreAccount() {
        let data = pendingSideStoreAccountData
        let filePassword = sideStoreFilePassword
        pendingSideStoreAccountData = nil
        sideStoreFilePassword = ""

        // Wait for the password alert to dismiss, otherwise the follow up alert is swallowed.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            do {
                guard let data else {
                    throw "No file selected."
                }

                let account = try SideStoreAccountImporter.importAccount(from: data, filePassword: filePassword)
                applyImportedSideStoreAccount(account)
            } catch {
                errorInfo = error.detailedDescription
                errorShow = true
            }
        }
    }

    func cancelSideStoreFilePassword() {
        pendingSideStoreAccountData = nil
        sideStoreFilePassword = ""
    }

    func applyImportedSideStoreAccount(_ account: SideStoreAccount) {
        viewModel.appleID = account.email
        viewModel.password = account.password ?? ""
        sharedModel.session = nil
        sharedModel.account = nil
        sharedModel.team = nil
        sharedModel.isLogin = false
        viewModel.availableTeams = []
        viewModel.teamSelectionShow = false
        email = account.email
        teamId = ""
        if account.password == nil {
            // SideStore only stores the Apple ID password when "Include Account Password" was ticked.
            importResultInfo = "Imported \(account.email).\nThe file does not contain your Apple ID password, so tap \"Sign in\" and enter it to continue."
        } else {
            importResultInfo = "Imported \(account.email).\nTap \"Sign in\" to continue."
        }
        importResultShow = true
    }

    func selectTeam(_ team: Team) {
        sharedModel.team = team
        sharedModel.isLogin = true
        email = sharedModel.account?.appleID ?? email
        teamId = team.identifier
        viewModel.availableTeams = []
        viewModel.teamSelectionShow = false
    }
    
    func cancelTeamSelection() {
        viewModel.availableTeams = []
        viewModel.teamSelectionShow = false
        sharedModel.session = nil
        sharedModel.account = nil
        sharedModel.team = nil
        sharedModel.isLogin = false
        email = ""
        teamId = ""
    }
    
    func teamTypeDescription(_ type: TeamType) -> String {
        switch type {
        case .free:
            return "Free"
        case .individual:
            return "Individual"
        case .organization:
            return "Organization"
        case .unknown:
            return "Unknown"
        }
    }
    
    func fetchClientInfo(from serverURL: String? = nil, expectedMode: String? = nil) async {
        let activeServer = serverURL ?? sharedModel.anisetteServerURL
        guard let url = URL(string: activeServer), url.host != nil,
              let scheme = url.scheme?.lowercased(), ["https", "http"].contains(scheme) else {
            errorInfo = "Anisette server URL must use HTTP or HTTPS.".loc
            errorShow = true
            return
        }
        
        let clientInfoURL = url.appendingPathComponent("v3").appendingPathComponent("client_info")
        var request = URLRequest(url: clientInfoURL)
        request.timeoutInterval = 10
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let json: [String : String]
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? -1
                throw NSError(domain: "AnisetteDataViewModel", code: status, userInfo: [
                    NSLocalizedDescriptionKey: String(format: "Anisette server client_info request failed (HTTP %d).".loc, status)
                ])
            }
            guard let json2 = try JSONSerialization.jsonObject(with: data) as? [String: String],
                  let clientInfo = json2["client_info"], !clientInfo.isEmpty,
                  let userAgent = json2["user_agent"], !userAgent.isEmpty else {
                throw NSError(domain: "AnisetteDataViewModel", code: -2, userInfo: [
                    NSLocalizedDescriptionKey: "Anisette server response is missing client_info or user_agent.".loc
                ])
            }
            json = [
                "client_info": DataManager.normalizedAnisetteClientInfo(clientInfo),
                "user_agent": DataManager.normalizedAnisetteUserAgent(userAgent)
            ]
            
        } catch {
            guard activeServer == sharedModel.anisetteServerURL,
                  expectedMode == nil || expectedMode == anisetteConfigMode else { return }
            errorInfo = error.localizedDescription
            errorShow = true
            return
        }
        guard activeServer == sharedModel.anisetteServerURL,
              expectedMode == nil || expectedMode == anisetteConfigMode else { return }
        if let fetchedClientInfo = json["client_info"] {
            sharedModel.anisetteClientInfo = fetchedClientInfo
        }
        if let fetchedUA = json["user_agent"] {
            sharedModel.anisetteUA = fetchedUA
        }
    }

}

extension UTType {
    /// The encrypted account backup exported by SideStore. It is not a registered type,
    /// so fall back to a dynamic type built from the file extension.
    static let sideStoreConfiguration = UTType(filenameExtension: "sideconf") ?? .data
}
