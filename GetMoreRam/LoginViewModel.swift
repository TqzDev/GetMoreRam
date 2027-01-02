//
//  LoginViewModel.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/15.
//
import SwiftUI
import UIKit
import SideSign
import AnisetteKit

@MainActor
class LoginViewModel: ObservableObject {
    static let shared = LoginViewModel()
    @Published var appleID = ""
    @Published var password = ""
    @Published var needVerificationCode = false
    @Published var verificationCode = ""
    @Published var loginModalShow = false
    @Published var teamSelectionShow = false
    @Published var isLoginInProgress = false
    @Published private(set) var isVerificationCodeSubmitting = false
    @Published var logs = ""
    @Published var availableTeams: [Team] = []
    @Published var launchLoginNotice: String?
    
    private var verificationCodeContinuation: CheckedContinuation<TwoFactorResponse, Never>?
    private var isAuthenticationCancellationRequested = false
    private var didAttemptLaunchRestore = false
    private var sessionRenewalTask: Task<Void, Error>?

    func restoreLoginOnLaunch() async {
        guard !didAttemptLaunchRestore else { return }
        didAttemptLaunchRestore = true

        let model = DataManager.shared.model
        if let session = model.session, model.account != nil, model.team != nil {
            guard session.isExpired else { return }
            do {
                try await renewExpiredSession()
                launchLoginNotice = "Session renewed automatically."
            } catch {
                launchLoginNotice = "Automatic session renewal failed.\n\(error.detailedDescription)"
            }
            return
        }

        guard let savedEmail = Keychain.shared.appleIDEmailAddress,
              let savedPassword = Keychain.shared.appleIDPassword,
              !savedEmail.isEmpty, !savedPassword.isEmpty else { return }

        let previousTeamID = model.team?.identifier
        appleID = savedEmail
        password = savedPassword
        loginModalShow = true
        do {
            guard try await authenticate(resetLogs: false) else {
                loginModalShow = false
                return
            }
            loginModalShow = false
            if let team = availableTeams.first(where: { $0.identifier == previousTeamID })
                ?? (availableTeams.count == 1 ? availableTeams.first : nil) {
                model.team = team
                model.isLogin = true
                availableTeams = []
                launchLoginNotice = "Signed in automatically."
            } else if !availableTeams.isEmpty {
                teamSelectionShow = true
                launchLoginNotice = "Signed in automatically. Choose a team in Settings."
            }
        } catch {
            loginModalShow = false
            launchLoginNotice = "Automatic sign-in failed.\n\(error.detailedDescription)"
        }
    }
    
    func submitVerificationCode() {
        guard !isVerificationCodeSubmitting,
              let verificationCodeContinuation else { return }

        self.verificationCodeContinuation = nil
        isVerificationCodeSubmitting = true
        verificationCodeContinuation.resume(returning: .verificationCode(verificationCode))
    }

    func cancelAuthentication() {
        guard isLoginInProgress else { return }

        isAuthenticationCancellationRequested = true

        let verificationCodeContinuation = verificationCodeContinuation
        self.verificationCodeContinuation = nil
        needVerificationCode = false
        verificationCode = ""
        isVerificationCodeSubmitting = false

        verificationCodeContinuation?.resume(returning: .cancel)
    }
    
    func authenticate(resetLogs: Bool = true) async throws -> Bool {
        if isLoginInProgress {
            return false
        }

        let sharedModel = DataManager.shared.model
        if sharedModel.anisetteSerialMode == "manual", !sharedModel.isValidCustomSerialNumber {
            throw "Custom Serial Number must contain exactly 10 letters and numbers, including at least one of each, with no special characters.".loc
        }
        
        if resetLogs { logs = "" }
        isLoginInProgress = true
        isAuthenticationCancellationRequested = false

        // Keep the submitted credentials even when Apple rejects this attempt,
        // so the LiveContainer login form can restore them on its next opening.
        Keychain.shared.appleIDEmailAddress = appleID.trimmingCharacters(in: .whitespacesAndNewlines)
        Keychain.shared.appleIDPassword = password
        logs += "\n=== Sign-in attempt ===\n"
        logs += "Started: \(ISO8601DateFormatter().string(from: Date()))\n"
        logs += "Apple ID: \(maskedAppleID(appleID))\n"
        logs += "App: \(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Get More Ram")\n"
        logs += "Bundle ID: \(Bundle.main.bundleIdentifier ?? "Unknown")\n"
        logs += "iOS: \(UIDevice.current.systemVersion)\n"
        logs += "Anisette server: \(sanitizedServerURL(DataManager.shared.model.anisetteServerURL))\n"
        
        defer {
            verificationCodeContinuation = nil
            needVerificationCode = false
            verificationCode = ""
            isLoginInProgress = false
            isVerificationCodeSubmitting = false
            isAuthenticationCancellationRequested = false
        }

        do {
            // Current public Anisette identities can be rejected by Apple's
            // environment gate. Reprovision a fresh identity and retry only that
            // specific pre-password error; other errors are returned immediately.
            let maximumIdentityAttempts = 20
            var authenticatedSession: AuthSession?
            for attempt in 1...maximumIdentityAttempts {
                var anisetteData = try await DataManager.fetchAnisetteData { msg in
                    await MainActor.run {
                        self.logs += msg
                    }
                }
                anisetteData.serialNumber = DataManager.shared.model.resolvedAnisetteSerialNumber
                anisetteData.clientInfo = DataManager.shared.model.anisetteClientInfo
                anisetteData.userAgent = DataManager.shared.model.anisetteUA
                DeveloperPortal.shared.customHeaders.grandSlam.userAgent = Constants.GrandSlam.userAgent
                DeveloperPortal.shared.customHeaders.appleAuth.userAgent = DataManager.shared.model.anisetteUA
                DeveloperPortal.shared.customHeaders.grandSlam.clientBundleID = Constants.GrandSlam.clientBundleID
                DeveloperPortal.shared.customHeaders.grandSlam.clientAppName = Constants.GrandSlam.clientAppName
                if attempt == 1 {
                    logs += "GrandSlam app name: \(DeveloperPortal.shared.customHeaders.grandSlam.clientAppName)\n"
                    logs += "GrandSlam bundle ID: \(DeveloperPortal.shared.customHeaders.grandSlam.clientBundleID)\n"
                    logs += "GrandSlam init cpd capp: \(DeveloperPortal.shared.customHeaders.grandSlam.clientAppName)\n"
                    logs += "GrandSlam init client app header: \(DeveloperPortal.shared.customHeaders.grandSlam.clientAppName)\n"
                    logs += "GrandSlam init client bundle ID header: \(DeveloperPortal.shared.customHeaders.grandSlam.clientBundleID)\n"
                    let configuredSerial = DataManager.shared.model.anisetteSerialNumber.trimmingCharacters(in: .whitespacesAndNewlines)
                    let serialSource = (DataManager.shared.model.anisetteSerialMode == "manual" && !configuredSerial.isEmpty && configuredSerial != "0") ? "Settings" : "generated synthetic"
                    logs += "Anisette provisioning serial source: \(serialSource) (value hidden)\n"
                    logs += "GrandSlam init serial source: same as provisioning (value hidden)\n"
                    logs += "GrandSlam User-Agent: \(DeveloperPortal.shared.customHeaders.grandSlam.userAgent)\n"
                    logs += "Anisette client info: \(DataManager.shared.model.anisetteClientInfo)\n"
                    logs += "Anisette user agent: \(DataManager.shared.model.anisetteUA)\n"
                }

                do {
                    authenticatedSession = try await DeveloperPortal.shared.authenticate(
                        appleID: appleID,
                        password: password,
                        anisetteData: anisetteData,
                        xcodeVersion: "26.0",
                        verificationHandler: { [weak self] request in
                            guard let self else { return .cancel }
                            return await self.respondToVerification(request)
                        }
                    )
                    break
                } catch let error as ServerError {
                    guard case .underlyingError(code: -29004, _) = error,
                          attempt < maximumIdentityAttempts,
                          !isAuthenticationCancellationRequested else {
                        throw error
                    }
                    logs += "Apple rejected this Anisette identity before checking the password. Creating a fresh identity (retry \(attempt + 1)/\(maximumIdentityAttempts)).\n"
                    Keychain.shared.identifier = nil
                    Keychain.shared.adiPb = nil
                }
            }

            guard let authentication = authenticatedSession else {
                throw DeveloperPortalError.authenticationHandshakeFailed(
                    cause: "Apple rejected all fresh Anisette identities. Try another Anisette server and sign in again."
                )
            }

            guard !isAuthenticationCancellationRequested else {
                throw CancellationError()
            }

            logs += "Successfully signed in\n"

            let teams = try await DeveloperPortal.shared.fetchTeams(
                for: authentication.account,
                session: authentication.session
            )
            guard !isAuthenticationCancellationRequested else {
                throw CancellationError()
            }

            DataManager.shared.model.account = authentication.account
            DataManager.shared.model.session = authentication.session
            logs += "Successfully fetched teams\n"
            availableTeams = teams

            return true
        } catch {
            if isAuthenticationCancellationRequested {
                throw CancellationError()
            }
            logs += "Sign-in failed:\n\(error.detailedDescription)\n"
            throw error
        }
    }

    /// Re-authenticate with credentials already kept in Keychain when the
    /// in-memory Developer Portal session expires. Keep the selected team.
    func renewExpiredSession() async throws {
        if let sessionRenewalTask {
            try await sessionRenewalTask.value
            return
        }

        let task = Task { @MainActor in
            try await performExpiredSessionRenewal()
        }
        sessionRenewalTask = task
        defer { sessionRenewalTask = nil }
        try await task.value
    }

    private func performExpiredSessionRenewal() async throws {
        guard let oldTeamID = DataManager.shared.model.team?.identifier else {
            throw "Cannot renew session because no team is selected."
        }
        guard let savedEmail = Keychain.shared.appleIDEmailAddress,
              let savedPassword = Keychain.shared.appleIDPassword,
              !savedEmail.isEmpty, !savedPassword.isEmpty else {
            throw "Session expired. Sign in again to continue."
        }

        logs += "Session expired. Signing in again automatically…\n"
        appleID = savedEmail
        password = savedPassword
        loginModalShow = true
        let signedIn: Bool
        do {
            signedIn = try await authenticate(resetLogs: false)
        } catch {
            loginModalShow = false
            throw error
        }
        guard signedIn,
              let renewedTeam = availableTeams.first(where: { $0.identifier == oldTeamID }) else {
            loginModalShow = false
            throw "Session renewed, but the previously selected team is no longer available. Choose a team in Settings."
        }
        DataManager.shared.model.team = renewedTeam
        DataManager.shared.model.isLogin = true
        availableTeams = []
        loginModalShow = false
        logs += "Session renewed automatically.\n"
    }

    private func respondToVerification(_ request: TwoFactorRequest) async -> TwoFactorResponse {
        guard !isAuthenticationCancellationRequested else { return .cancel }

        if case .selectDeliveryMethod(let preferredMode, let phoneNumbers) = request {
            switch preferredMode {
            case .trustedDevice:
                return .requestTrustedDevice
            case .sms:
                return .requestSMS(phoneID: phoneNumbers.first?.id ?? "1")
            case .voice:
                return .requestVoice(phoneID: phoneNumbers.first?.id ?? "1")
            }
        }

        if let error = request.error {
            logs += "\(error)\n"
        }
        return await withCheckedContinuation { continuation in
            verificationCodeContinuation = continuation
            verificationCode = ""
            needVerificationCode = true
            isVerificationCodeSubmitting = false
        }
    }

    private func maskedAppleID(_ value: String) -> String {
        guard let separator = value.firstIndex(of: "@") else { return "•••" }
        return "\(value.prefix(1))•••\(value[separator...])"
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
