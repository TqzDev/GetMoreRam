//
//  AppIDViewModel.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/15.
//
import SwiftUI
import SideSign

class AppIDModel : ObservableObject, Hashable {
    static func == (lhs: AppIDModel, rhs: AppIDModel) -> Bool {
        return lhs === rhs
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
    
    var appID: AppID
    @Published var bundleID: String
    @Published var result: String = ""
    
    init(appID: AppID) {
        self.appID = appID
        bundleID = appID.bundleIdentifier
    }
    
    func addIncreasedMemory() async throws {
        try await renewSessionIfExpired()
        guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
            throw "Please Login First"
        }

        do {
            try await DeveloperPortal.shared.setIncreasedMemoryLimit(for: appID, team: team, session: session, enabled: true)
        } catch {
            guard isSessionExpiry(error) else { throw error }
            try await LoginViewModel.shared.renewExpiredSession()
            guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
                throw "Automatic sign-in completed without a valid session."
            }
            try await DeveloperPortal.shared.setIncreasedMemoryLimit(for: appID, team: team, session: session, enabled: true)
        }
        
        result = "\(appID)"
    }

    func removeIncreasedMemory() async throws {
        try await renewSessionIfExpired()
        guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
            throw "Please Login First"
        }

        do {
            try await DeveloperPortal.shared.setIncreasedMemoryLimit(for: appID, team: team, session: session, enabled: false)
        } catch {
            guard isSessionExpiry(error) else { throw error }
            try await LoginViewModel.shared.renewExpiredSession()
            guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
                throw "Automatic sign-in completed without a valid session."
            }
            try await DeveloperPortal.shared.setIncreasedMemoryLimit(for: appID, team: team, session: session, enabled: false)
        }

        result = "\(appID)"
    }

    func check() async throws -> Bool {
        try await renewSessionIfExpired()
        guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
            throw "Please Login First"
        }

        let profile: ProvisioningProfile
        do {
            profile = try await DeveloperPortal.shared.downloadProvisioningProfile(for: appID, team: team, session: session)
        } catch {
            guard isSessionExpiry(error) else { throw error }
            try await LoginViewModel.shared.renewExpiredSession()
            guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
                throw "Automatic sign-in completed without a valid session."
            }
            profile = try await DeveloperPortal.shared.downloadProvisioningProfile(for: appID, team: team, session: session)
        }

        guard profile.bundleIdentifier == appID.bundleIdentifier else {
            throw "Apple returned a provisioning profile for a different App ID."
        }
        let hasIncreasedMemoryLimit = profile.entitlements["com.apple.developer.kernel.increased-memory-limit"] as? Bool == true
        result = "\(appID)\n\("Provisioning profile".loc): \(profile.name)\n\("Entitlement".loc) com.apple.developer.kernel.increased-memory-limit: \(hasIncreasedMemoryLimit ? "true" : "false or missing")"
        return hasIncreasedMemoryLimit
    }

    private func isSessionExpiry(_ error: Error) -> Bool {
        if let serverError = error as? ServerError,
           case .underlyingError(code: 1100, _) = serverError {
            return true
        }
        let message = error.detailedDescription.lowercased()
        return message.contains("session expired") || message.contains("session has expired") ||
            message.contains("unauthorized") ||
            message.contains("authentication required") || message.contains("invalid session")
    }

    private func renewSessionIfExpired() async throws {
        if let session = DataManager.shared.model.session, session.isExpired {
            try await LoginViewModel.shared.renewExpiredSession()
        }
    }
    
}

class AppIDViewModel : ObservableObject {
    @Published var appIDs : [AppIDModel] = []
    @Published var logs = ""
    
    func fetchAppIDs() async throws {
        try await renewSessionIfExpired()
        guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
            throw "Please Login First"
        }

        await MainActor.run {
            logs += "Fetching App IDs for team \(team.identifier)...\n"
        }
        do {
            let ids: [AppID]
            do {
                ids = try await DeveloperPortal.shared.fetchAppIDs(for: team, session: session)
            } catch {
                guard isSessionExpiry(error) else { throw error }
                try await LoginViewModel.shared.renewExpiredSession()
                guard let renewedTeam = DataManager.shared.model.team,
                      let renewedSession = DataManager.shared.model.session else {
                    throw "Automatic sign-in completed without a valid session."
                }
                ids = try await DeveloperPortal.shared.fetchAppIDs(for: renewedTeam, session: renewedSession)
            }
            if ids.isEmpty {
                throw "No App ID was found. Are you logged into the wrong account?"
            }

            await MainActor.run {
                appIDs.removeAll()
                for id in ids {
                    appIDs.append(AppIDModel(appID: id))
                }
                logs += "Fetched \(ids.count) App IDs from team \(team.identifier).\n"
            }
        } catch {
            let details = error.detailedDescription
            await MainActor.run {
                logs += "Fetching App IDs failed:\n\(details)\n"
            }
            throw error
        }
    }

    private func renewSessionIfExpired() async throws {
        if let session = DataManager.shared.model.session, session.isExpired {
            try await LoginViewModel.shared.renewExpiredSession()
        }
    }

    private func isSessionExpiry(_ error: Error) -> Bool {
        if let serverError = error as? ServerError,
           case .underlyingError(code: 1100, _) = serverError {
            return true
        }
        let message = error.detailedDescription.lowercased()
        return message.contains("session expired") || message.contains("session has expired") ||
            message.contains("unauthorized") ||
            message.contains("authentication required") || message.contains("invalid session")
    }
}

private extension DeveloperPortal {
    // SideSign's updateAppID uses the plist feature API. This capability uses the JSON bundle ID API.
    func setIncreasedMemoryLimit(for appID: AppID, team: Team, session: Session, enabled: Bool) async throws {
        let url = servicesBaseURL.appendingPathComponent("bundleIds").appendingPathComponent(appID.identifier)
        let capability: [String: Any] = [
            "type": "bundleIdCapabilities",
            "attributes": ["enabled": enabled, "settings": []],
            "relationships": [
                "capability": ["data": ["type": "capabilities", "id": "INCREASED_MEMORY_LIMIT"]]
            ]
        ]
        let payload: [String: Any] = [
            "data": [
                "type": "bundleIds",
                "id": appID.identifier,
                "attributes": [
                    "identifier": appID.bundleIdentifier,
                    "teamId": team.identifier,
                    "seedId": team.identifier,
                    "bundleType": "bundle",
                    "name": appID.name,
                    "hasExclusiveManagedCapabilities": false
                ],
                "relationships": ["bundleIdCapabilities": ["data": [capability]]]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let anisetteData = try await DataManager.fetchAnisetteData()
        AnisetteDataManager.toHTTPHeaders(data: anisetteData).forEach {
            request.setValue($0.value, forHTTPHeaderField: $0.key)
        }
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("en-us", forHTTPHeaderField: "Accept-Language")
        request.setValue(customHeaders.developerServices.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(customHeaders.grandSlam.authApp, forHTTPHeaderField: "X-Apple-App-Info")
        request.setValue(session.xcodeVersion, forHTTPHeaderField: "X-Xcode-Version")
        request.setValue(session.dsid, forHTTPHeaderField: "X-Apple-I-Identity-Id")
        request.setValue(session.authToken, forHTTPHeaderField: "X-Apple-GS-Token")
        request.setValue(session.anisetteData.locale, forHTTPHeaderField: "X-Apple-I-Locale")

        let (data, response) = try await URLSession.shared.data(for: request)
        let body = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(statusCode), body?["data"] is [String: Any] else {
            let errors = body?["errors"] as? [[String: Any]]
            let message = errors?.first?["detail"] as? String ?? body?["error"] as? String
            throw message ?? "Unable to update the Increased Memory Limit setting (HTTP \(statusCode))."
        }
    }
}
