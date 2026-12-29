//
//  Shared.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/15.
//
import SwiftUI
import SideSign
import AnisetteKit

class AlertHelper<T> : ObservableObject {
    @Published var show = false
    private var result : T?
    private var c : CheckedContinuation<Void, Never>? = nil
    
    func open() async -> T? {
        await withCheckedContinuation { c in
            self.c = c
            Task { await MainActor.run {
                self.show = true
            }}
        }
        return self.result
    }
    
    func close(result: T?) {
        if let c {
            self.result = result
            c.resume()
            self.c = nil
        }
        DispatchQueue.main.async {
            self.show = false
        }

    }
}
typealias YesNoHelper = AlertHelper<Bool>

class InputHelper : AlertHelper<String> {
    @Published var initVal = ""
    
    func open(initVal: String) async -> String? {
        self.initVal = initVal
        return await super.open()
    }
    
    override func open() async -> String? {
        self.initVal = ""
        return await super.open()
    }
}

extension String: @retroactive Error {}
extension String: @retroactive LocalizedError {
    public var errorDescription: String? { return self }
        
//    private static var enBundle : Bundle? = {
//        let language = "en"
//        let path = Bundle.main.path(forResource:language, ofType: "lproj")
//        let bundle = Bundle(path: path!)
//        return bundle
//    }()
    
    var loc: String {
//        let message = NSLocalizedString(self, comment: "")
//        if message != self {
//            return message
//        }
//
//        if let forcedString = String.enBundle?.localizedString(forKey: self, value: nil, table: nil){
//            return forcedString
//        }else {
            return self
//        }
    }
    
    func localizeWithFormat(_ arguments: CVarArg...) -> String{
        String.localizedStringWithFormat(self.loc, arguments)
    }
    
}

class SharedModel: ObservableObject {
    @Published var isLogin = false
    @AppStorage("AnisetteServer") var anisetteServerURL = "https://ani.jkcoxson.com"
    @AppStorage("AnisetteClientInfo") var anisetteClientInfo = "<MacBookPro13,3> <Mac OS X;10.12.6;16G29> <com.apple.AuthKit/1 (com.apple.akd/1.0)>"
    @AppStorage("AnisetteUA") var anisetteUA = "akd/1.0 CFNetwork/811.5.4 Darwin/16.7.0"
    @AppStorage("AnisetteProvisioningServer") var anisetteProvisioningServer = ""
    var anisetteHeader: AnisetteRequestHeaders?
    var session: Session?
    var account: Account?
    var team: Team?
}

class DataManager {
    static let shared = DataManager()
    let model = SharedModel()

    // Public Anisette servers may return a client profile whose OS build and
    // CFNetwork version do not agree. Apple has recently rejected those profiles
    // with GrandSlam -29004. This profile is a currently accepted AuthKit identity.
    static let appleSignInClientInfo = "<MacBookPro17,1> <Mac OS X;26.2.2;25C56> <com.apple.AuthKit/1 (com.apple.akd/1.0)>"
    static let appleSignInUserAgent = "akd/1.0 CFNetwork/3896.200.61 Darwin/27.2.0"

    /// Normalize public Anisette server profiles to a known compatible AuthKit
    /// profile. The returned server profile can combine an OS version and build
    /// number that Apple rejects at the initial GrandSlam request.
    static func normalizedAnisetteClientInfo(_: String) -> String {
        return appleSignInClientInfo
    }

    static func normalizedAnisetteUserAgent(_: String) -> String {
        return appleSignInUserAgent
    }
    
    public static func fetchAnisetteData(logger: (((String) async->Void))? = nil ) async throws -> AnisetteData {
        let server = DataManager.shared.model.anisetteServerURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: server), url.host != nil,
              let scheme = url.scheme?.lowercased(), ["https", "http"].contains(scheme) else {
            throw AnisetteError.invalidURL
        }
        var sanitizedURL = URLComponents(url: url, resolvingAgainstBaseURL: false)
        sanitizedURL?.user = nil
        sanitizedURL?.password = nil
        sanitizedURL?.query = nil
        sanitizedURL?.fragment = nil
        await logger?("Anisette URL: \(sanitizedURL?.string ?? url.host ?? "Unknown")\n")

        // Client info and user agent are tied to the selected v3 server. Refresh them
        // before provisioning so a server change cannot leave stale Apple headers behind.
        let clientInfoURL = url.appendingPathComponent("v3").appendingPathComponent("client_info")
        var clientInfoRequest = URLRequest(url: clientInfoURL)
        clientInfoRequest.timeoutInterval = 15
        let (clientInfoData, clientInfoResponse) = try await URLSession.shared.data(for: clientInfoRequest)
        guard let httpResponse = clientInfoResponse as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            let status = (clientInfoResponse as? HTTPURLResponse)?.statusCode ?? -1
            throw NSError(domain: "AnisetteServer", code: status, userInfo: [
                NSLocalizedDescriptionKey: "Anisette server client_info request failed (HTTP \(status))."
            ])
        }
        guard let clientInfoJSON = try JSONSerialization.jsonObject(with: clientInfoData) as? [String: Any],
              let clientInfo = (clientInfoJSON["client_info"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !clientInfo.isEmpty,
              let userAgent = (clientInfoJSON["user_agent"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !userAgent.isEmpty else {
            throw NSError(domain: "AnisetteServer", code: -2, userInfo: [
                NSLocalizedDescriptionKey: "Anisette server returned invalid client_info or user_agent values."
            ])
        }
        let compatibleClientInfo = normalizedAnisetteClientInfo(clientInfo)
        let compatibleUserAgent = normalizedAnisetteUserAgent(userAgent)
        DataManager.shared.model.anisetteClientInfo = compatibleClientInfo
        DataManager.shared.model.anisetteUA = compatibleUserAgent
        if compatibleClientInfo != clientInfo || compatibleUserAgent != userAgent {
            await logger?("Using the compatible AuthKit client profile for Apple sign-in.\n")
        }
        await logger?("Fetched current Anisette client info\n")

        let keychain = Keychain.shared
        let provisioningServer = url.host?.lowercased() ?? url.absoluteString
        if DataManager.shared.model.anisetteProvisioningServer != provisioningServer {
            // An ADI blob is provisioned by a specific server and must not be reused
            // after switching servers. Keep the device identifier, but provision a new blob.
            keychain.adiPb = nil
            await logger?("Anisette server changed. Starting fresh provisioning.\n")
        }
        let savedIdentifier = keychain.anisetteDeviceIdentifier
        let identifier = savedIdentifier ?? UUID()
        let savedBlob = savedIdentifier == nil ? nil : keychain.adiPb.flatMap { Data(base64Encoded: $0) }
        let manager = AnisetteDataManager(mode: .remote(server: url))

        let result: (data: AnisetteData, newAdiBlob: Data?)
        let headers = AnisetteRequestHeaders().with {
            $0.clientInfo = DataManager.shared.model.anisetteClientInfo
            $0.userAgent = DataManager.shared.model.anisetteUA
        }
        DataManager.shared.model.anisetteHeader = headers
        do {
            result = try await manager.fetchAnisetteData(identifier: identifier, existingAdiBlob: savedBlob, headers: headers)
            
        } catch SideSign.AnisetteError.badServerResponse(_, let payload)
            where savedBlob != nil && payload.contains("-45061") && !Task.isCancelled {
            await logger?("Anisette provisioning expired. Retrying…\n")
            keychain.adiPb = nil
            result = try await manager.fetchAnisetteData(identifier: identifier, headers: headers)
        }

        guard !Task.isCancelled else { throw CancellationError() }
        if let newBlob = result.newAdiBlob {
            keychain.identifier = withUnsafeBytes(of: identifier.uuid) { Data($0).base64EncodedString() }
            keychain.adiPb = newBlob.base64EncodedString()
        }
        DataManager.shared.model.anisetteProvisioningServer = provisioningServer
        await logger?("Successfully fetched Anisette data\n")
        return result.data
    }
}

extension Error {
    var detailedDescription: String {
        let localizedError = self as? LocalizedError
        var lines: [String] = []
        
        if let description = localizedError?.errorDescription, !description.isEmpty {
            lines.append(description)
        } else {
            let nsError = self as NSError
            lines.append(nsError.localizedDescription)
        }
        
        if let failureReason = localizedError?.failureReason, !failureReason.isEmpty {
            lines.append("Reason: \(failureReason)")
        }
        
        if let recoverySuggestion = localizedError?.recoverySuggestion, !recoverySuggestion.isEmpty {
            lines.append("Suggestion: \(recoverySuggestion)")
        }
        
        let nsError = self as NSError
        if nsError.domain != NSCocoaErrorDomain || nsError.code != 0 {
            lines.append("Domain: \(nsError.domain)")
            lines.append("Code: \(nsError.code)")
        }
        
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error {
            lines.append("Underlying: \(underlying.detailedDescription)")
        }
        
        return lines.joined(separator: "\n")
    }
}
