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

        var updatedAppID: AppID
        do {
            updatedAppID = try await DeveloperPortal.shared.updateAppID(
                appIDWithIncreasedMemoryEnabled(), team: team, session: session
            )
        } catch {
            guard isSessionExpiry(error) else { throw error }
            try await LoginViewModel.shared.renewExpiredSession()
            guard let team = DataManager.shared.model.team, let session = DataManager.shared.model.session else {
                throw "Automatic sign-in completed without a valid session."
            }
            updatedAppID = try await DeveloperPortal.shared.updateAppID(
                appIDWithIncreasedMemoryEnabled(), team: team, session: session
            )
        }

        guard try await check() else {
            throw "The App ID update request completed, but the provisioning profile does not contain the Increased Memory Limit entitlement. Apple has not confirmed that the capability is enabled."
        }

        var verifiedAppID = updatedAppID
        verifiedAppID.features[.increasedMemoryLimit] = "true"
        appID = verifiedAppID
        
        result = "\(appID)"
    }

    private func appIDWithIncreasedMemoryEnabled() -> AppID {
        var updated = appID
        updated.features[.increasedMemoryLimit] = "true"
        return updated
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
        if let iml = profile.entitlements["com.apple.developer.kernel.increased-memory-limit"] as? Bool, iml {
            return true
        } else {
            return false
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
