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

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(Color.accentColor)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
    }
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
    @AppStorage("appLanguage") private var appLanguage = "en"
    @AppStorage("AnisetteConfigMode") private var anisetteConfigMode = "serverList"
    @AppStorage("AnisetteSerialMode") private var anisetteSerialMode = "auto"
    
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


    var body: some View {
        NavigationStack {
        Form {
            Section {
                ModernTabHeader(title: "Settings".loc, systemImage: "gearshape.fill")
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
            }
            Section {
                if sharedModel.isLogin {
                    HStack {
                        Text("Email".loc)
                        Spacer()
                        Text(email)
                    }
                    HStack {
                        Text("Team ID".loc)
                        Spacer()
                        Text(teamId)
                    }
                } else {
                    Button("Sign in".loc) {
                        viewModel.loginModalShow = true
                    }
                    
                    Button("Import SideStore Account".loc) {
                        isImportingSideStoreAccount = true
                    }
                    .disabled(viewModel.isLoginInProgress)
                }
            } header: {
                SettingsCardHeader(title: "Account".loc, systemImage: "person.crop.circle")
            } footer: {
                Text("If you use SideStore and are already signed in, please also try exporting SideStore Account from SideStore settings and import it here to sign in. SideStore 0.6.4+ required.".loc)
            }

            Section {
                Picker("Theme".loc, selection: $appTheme) {
                    Text("Light".loc).tag("light")
                    Text("Dark".loc).tag("dark")
                }
                Picker("Language".loc, selection: $appLanguage) {
                    Text("English".loc).tag("en")
                    Text("Thai".loc).tag("th")
                }
            } header: {
                SettingsCardHeader(title: "Appearance".loc, systemImage: "circle.lefthalf.filled")
            }

            Section {
                Picker("Configuration Mode".loc, selection: $anisetteConfigMode) {
                    Text("Server List".loc).tag("serverList")
                    Text("Custom".loc).tag("custom")
                }

                if anisetteConfigMode == "serverList" {
                    if anisetteServers.isEmpty {
                        Text("No servers are loaded. Refresh the list to try again.".loc)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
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
                    }

                    Text(sharedModel.anisetteServerURL)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    headerValueRow(title: "Client Info".loc, value: sharedModel.anisetteClientInfo)
                    headerValueRow(title: "User Agent".loc, value: sharedModel.anisetteUA)

                } else {
                    headerFieldRow(title: "Server URL".loc, headerKey: "", text: $sharedModel.anisetteServerURL, placeholder: "https://....", isMultiline: true)
                    headerFieldRow(title: "Client Info".loc, headerKey: "", text: $sharedModel.anisetteClientInfo, placeholder: "<MacBookPro> ...", isMultiline: true)
                    headerFieldRow(title: "User Agent".loc, headerKey: "", text: $sharedModel.anisetteUA, placeholder: "akd/1.0 ...", isMultiline: true)
                }

                Picker("Serial Number".loc, selection: $anisetteSerialMode) {
                    Text("Auto Generated".loc).tag("auto")
                    Text("Enter Manually".loc).tag("manual")
                }
                headerFieldRow(
                    title: "Serial Number".loc,
                    headerKey: "X-Apple-I-SRL-NO",
                    text: Binding(
                        get: { anisetteSerialMode == "auto" ? sharedModel.resolvedAnisetteSerialNumber : sharedModel.anisetteSerialNumber },
                        set: { if anisetteSerialMode == "manual" { sharedModel.anisetteSerialNumber = $0 } }
                    ),
                    placeholder: "Serial Number".loc
                )
                .disabled(anisetteSerialMode == "auto")
            } header: {
                HStack {
                    SettingsCardHeader(title: "Anisette Server Settings".loc, systemImage: "server.rack")
                    Spacer()
                    Button {
                        if anisetteConfigMode == "serverList" {
                            Task { await refreshAnisetteServerCatalog() }
                        } else {
                            Task { await fetchClientInfo() }
                        }
                    } label: {
                        Label((anisetteConfigMode == "serverList" ? "Refresh" : "Fetch").loc,
                              systemImage: anisetteConfigMode == "serverList" ? "arrow.clockwise" : "arrow.down.circle")
                    }
                    .disabled(isLoadingAnisetteServers)
                }
            }

            Section {
                HStack {
                    Text("Installed version".loc)
                    Spacer()
                    Text(installedVersion)
                        .foregroundStyle(.secondary)
                }
                Button {
                    Task { await checkForUpdates() }
                } label: {
                    if isCheckingForUpdates {
                        ProgressView("Checking for updates…".loc)
                    } else {
                        Text("Check for Updates".loc)
                    }
                }
                .disabled(isCheckingForUpdates)

                if !updateMessage.isEmpty {
                    Text(updateMessage)
                        .font(.footnote)
                        .foregroundStyle(updateAvailable ? Color.accentColor : Color.secondary)
                }

                if updateAvailable, let latestIPAURL {
                    Button("Download Update".loc) {
                        openURL(latestIPAURL)
                    }
                }
            } header: {
                SettingsCardHeader(title: "App Updates".loc, systemImage: "arrow.down.app.fill")
            }

            Section {
                Button("Clean Up Keychain".loc, role: .destructive) {
                    cleanupConfirmation = true
                }
            } header: {
                SettingsCardHeader(title: "Maintenance".loc, systemImage: "wrench.and.screwdriver")
            }
            .alert("Clean Up Keychain".loc, isPresented: $cleanupConfirmation) {
                Button("Cancel".loc, role: .cancel) { }
                Button("Clean Up Keychain".loc, role: .destructive) {
                    cleanUp()
                }
            } message: {
                Text("This will clear app data except Serial Number and Apple ID credentials, then close the app.".loc)
            }
        }
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
        .modifier(SettingsSectionSpacing())
        .background(Color(uiColor: .systemGroupedBackground))
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle("")
        .alert("Error".loc, isPresented: $errorShow){
            Button("OK".loc, action: {
            })
        } message: {
            Text(errorInfo)
        }
        .alert("SideStore Account".loc, isPresented: $importResultShow){
            Button("OK".loc, action: {
            })
        } message: {
            Text(importResultInfo)
        }
        .alert("File Password".loc, isPresented: $sideStoreFilePasswordShow){
            SecureField("Password", text: $sideStoreFilePassword)
            Button("Import".loc, action: {
                importEncryptedSideStoreAccount()
            })
            Button("Cancel".loc, role: .cancel, action: {
                cancelSideStoreFilePassword()
            })
        } message: {
            Text("This SideStore account file is encrypted. Enter the file password you chose while exporting it from SideStore.".loc)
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
        }
        .sheet(isPresented: $viewModel.teamSelectionShow) {
            teamSelectionView
        }
        .onAppear {
            if appTheme == "black" { appTheme = "dark" }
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
            Form {
                Section {
                    TextField("Apple ID".loc, text: $viewModel.appleID)
                        .textContentType(.username)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .disabled(viewModel.isLoginInProgress)
                    SecureField("Password".loc, text: $viewModel.password)
                        .textContentType(.password)
                        .disabled(viewModel.isLoginInProgress)
                    if !viewModel.needVerificationCode {
                        Button("Continue".loc) {
                            Task { await loginButtonClicked() }
                        }
                        .disabled(continueButtonDisabled)
                    }
                } header: {
                    SettingsCardHeader(title: "Account".loc, systemImage: "person.crop.circle")
                }
                if viewModel.needVerificationCode {
                    Section {
                        TextField("", text: $viewModel.verificationCode)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .disabled(viewModel.isVerificationCodeSubmitting)
                        Button("Continue".loc) {
                            Task { await loginButtonClicked() }
                        }
                        .disabled(continueButtonDisabled)
                    } header: {
                        SettingsCardHeader(title: "Verification Code".loc, systemImage: "number")
                    }
                }
                Section {
                    Text(viewModel.logs)
                        .font(.system(.subheadline, design: .monospaced))
                } header: {
                    SettingsCardHeader(title: "Debugging".loc, systemImage: "ladybug")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Sign in".loc)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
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
    
    var teamSelectionView: some View {
        NavigationStack {
            List {
                ForEach(Array(viewModel.availableTeams.enumerated()), id: \.offset) { _, team in
                    Button {
                        selectTeam(team)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(team.name)
                                .foregroundStyle(.primary)
                            Text("\(team.identifier) · \(teamTypeDescription(team.type))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Choose Team".loc)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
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
            HStack {
                Text(title)
                    .font(.system(size: 15))
                .foregroundColor(.primary)
                Spacer()
                Text(headerKey)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            
            if isMultiline {
                #if !os(tvOS)
                TextEditor(text: text)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.primary)
                    .frame(minHeight: 64)
                    .padding(6)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(8)
                #else
                TextField(placeholder, text: text)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.primary)
                    .padding(8)
                    .background(Color.primary.opacity(0.05))
                    .cornerRadius(8)
                #endif
            } else {
                TextField(placeholder, text: text)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.primary)
                    .autocapitalization(autocapitalization)
                    .disableAutocorrection(true)
                    .padding(8)
                    .background(Color.primary.opacity(0.05))
                    .cornerRadius(8)
            }
        }

    }

    private func headerValueRow(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(.primary)
            Text(value)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
        .padding(.vertical, 4)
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
