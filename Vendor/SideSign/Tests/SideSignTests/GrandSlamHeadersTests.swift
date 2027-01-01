import Foundation
import Testing
@testable import SideSign

@Suite("GrandSlam App Identity Headers Tests")
struct GrandSlamHeadersTests {
    private func sampleAnisetteData() -> AnisetteData {
        AnisetteData(
            machineID: "test-mid",
            oneTimePassword: "test-otp",
            localUserID: "0",
            routingInfo: "17106176",
            deviceID: "00000000-0000-0000-0000-000000000000",
            serialNumber: "0",
            clientInfo: "<MacBookPro18,3> <Mac OS X;26.6;25F84> <com.apple.AuthKit/1 (com.apple.akd/1.0)>",
            userAgent: "AuthKit/1 (Macintosh; OS X 26.6) (com.apple.akd/1.0)",
            clientTime: "2026-12-26T00:00:00Z",
            locale: "en_US",
            timeZone: "UTC"
        )
    }

    @Test
    func defaultGrandSlamHeadersIncludeAppIdentity() {
        let headers = SideSignHeaders()
        #expect(headers.grandSlam.clientBundleID == "com.apple.dt.Xcode")
        #expect(headers.grandSlam.clientAppName == "Xcode")
    }

    @Test
    func legacyGrandSlamJSONDecodesWithAppIdentityDefaults() throws {
        let legacyJSON = """
        {
          "service": "iCloud",
          "headerVersion": "1.0.1",
          "authApp": "com.apple.gs.xcode.auth",
          "userAgent": "AuthKit/1 (Macintosh; OS X 26.6) (com.apple.dt.Xcode/26.0)"
        }
        """
        let decoded = try JSONDecoder().decode(SideSignHeaders.GrandSlam.self, from: Data(legacyJSON.utf8))
        #expect(decoded.service == "iCloud")
        #expect(decoded.clientBundleID == Constants.GrandSlam.clientBundleID)
        #expect(decoded.clientAppName == Constants.GrandSlam.clientAppName)
    }

    @Test
    func authenticationRequestIncludesDefaultAppIdentityHeaders() throws {
        let portal = DeveloperPortal()
        let request = try portal.makeAuthenticationRequest(
            parameters: ["o": "init", "u": "user@example.com"],
            anisetteData: sampleAnisetteData()
        )
        #expect(request.url == Constants.URLs.grandSlamAuth)
        #expect(request.value(forHTTPHeaderField: "User-Agent") == Constants.GrandSlam.userAgent)
        #expect(request.value(forHTTPHeaderField: "X-Apple-I-Client-Bundle-Id") == "com.apple.dt.Xcode")
        #expect(request.value(forHTTPHeaderField: "X-Apple-Client-App-Name") == "Xcode")
        #expect(request.value(forHTTPHeaderField: "X-Apple-I-SRL-NO") == Constants.GrandSlam.fallbackSerialNumber)
    }

    @Test
    func authenticationRequestUsesConfiguredAnisetteSerialNumber() throws {
        var anisette = sampleAnisetteData()
        anisette.serialNumber = "C01234567890"
        let request = try DeveloperPortal().makeAuthenticationRequest(
            parameters: ["o": "init", "u": "user@example.com"],
            anisetteData: anisette
        )
        #expect(request.value(forHTTPHeaderField: "X-Apple-I-SRL-NO") == "C01234567890")
    }

    @Test
    func anisetteIdentifiersAreRedactedFromHeaderLogs() {
        let sensitiveHeaders = [
            "X-Apple-I-MD": "one-time-password",
            "X-Apple-I-MD-M": "machine-id",
            "X-Apple-I-MD-LU": "local-user-id",
            "X-Apple-I-MD-RINFO": "routing-info",
            "X-Mme-Device-Id": "device-id",
            "X-Apple-I-SRL-NO": "C01234567890"
        ]
        let sanitized = sanitizeHeadersForLogging(sensitiveHeaders)
        for (key, value) in sensitiveHeaders {
            #expect(sanitized[key] != value)
            #expect(sanitized[key]?.hasSuffix(String(value.suffix(4))) == true)
        }
        #expect(sanitized["X-Apple-I-SRL-NO"] == "••••••••7890")
    }

    @Test
    func authenticationInitPayloadIncludesConfiguredAppNameInCpd() throws {
        let portal = DeveloperPortal()
        let clientDictionary = portal.makeAuthenticationClientDictionary(anisetteData: sampleAnisetteData())
        #expect(clientDictionary["capp"] as? String == "Xcode")

        let request = try portal.makeAuthenticationRequest(
            parameters: ["o": "init", "u": "user@example.com", "cpd": clientDictionary],
            anisetteData: sampleAnisetteData()
        )
        let body = try #require(request.httpBody)
        let plist = try #require(PropertyListSerialization.propertyList(from: body, options: [], format: nil) as? [String: any Sendable])
        let requestPayload = try #require(plist["Request"] as? [String: any Sendable])
        let cpd = try #require(requestPayload["cpd"] as? [String: any Sendable])
        #expect(requestPayload["o"] as? String == "init")
        #expect(cpd["capp"] as? String == "Xcode")
    }

    @Test
    func authenticationRequestRespectsCustomAndEmptyAppIdentityHeaders() throws {
        let customPortal = DeveloperPortal(
            customHeaders: SideSignHeaders(
                grandSlam: .init(clientBundleID: "com.example.App", clientAppName: "ExampleApp")
            )
        )
        let customRequest = try customPortal.makeAuthenticationRequest(
            parameters: ["o": "complete", "u": "user@example.com"],
            anisetteData: sampleAnisetteData()
        )
        #expect(customRequest.value(forHTTPHeaderField: "X-Apple-I-Client-Bundle-Id") == "com.example.App")
        #expect(customRequest.value(forHTTPHeaderField: "X-Apple-Client-App-Name") == "ExampleApp")

        let omittedPortal = DeveloperPortal(
            customHeaders: SideSignHeaders(
                grandSlam: .init(clientBundleID: "", clientAppName: "")
            )
        )
        let omittedRequest = try omittedPortal.makeAuthenticationRequest(
            parameters: ["o": "init", "u": "user@example.com"],
            anisetteData: sampleAnisetteData()
        )
        #expect(omittedRequest.value(forHTTPHeaderField: "X-Apple-I-Client-Bundle-Id") == nil)
        #expect(omittedRequest.value(forHTTPHeaderField: "X-Apple-Client-App-Name") == nil)
    }
}
