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
        guard UserDefaults.standard.string(forKey: "appLanguage") == "th" else { return self }
        return Self.thaiTranslations[self] ?? self
    }

    private static var thaiTranslations: [String: String] { [
        "App IDs": "App IDs",
        "Settings": "\u{e01}\u{e32}\u{e23}\u{e15}\u{e31}\u{e49}\u{e07}\u{e04}\u{e48}\u{e32}",
        "Logs": "\u{e1a}\u{e31}\u{e19}\u{e17}\u{e36}\u{e01}",
        "Refresh": "\u{e23}\u{e35}\u{e40}\u{e1f}\u{e23}\u{e0a}",
        "Server Response": "\u{e01}\u{e32}\u{e23}\u{e15}\u{e2d}\u{e1a}\u{e01}\u{e25}\u{e31}\u{e1a}\u{e08}\u{e32}\u{e01}\u{e40}\u{e0b}\u{e34}\u{e23}\u{e4c}\u{e1f}\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}",
        "Add Increased Memory Limit": "\u{e40}\u{e1e}\u{e34}\u{e48}\u{e21}\u{e02}\u{e35}\u{e14}\u{e08}\u{e33}\u{e01}\u{e31}\u{e14}\u{e2b}\u{e19}\u{e48}\u{e27}\u{e22}\u{e04}\u{e27}\u{e32}\u{e21}\u{e08}\u{e33}",
        "Remove Increased Memory Limit": "\u{e19}\u{e33} Increased Memory Limit \u{e2d}\u{e2d}\u{e01}",
        "Check": "\u{e15}\u{e23}\u{e27}\u{e08}\u{e2a}\u{e2d}\u{e1a}",
        "Copy": "\u{e04}\u{e31}\u{e14}\u{e25}\u{e2d}\u{e01}",
        "Copied": "\u{e04}\u{e31}\u{e14}\u{e25}\u{e2d}\u{e01}\u{e41}\u{e25}\u{e49}\u{e27}",
        "Account": "\u{e1a}\u{e31}\u{e0d}\u{e0a}\u{e35}",
        "Appearance": "การแสดงผล",
        "Mode": "รูปแบบ",
        "Theme": "\u{e18}\u{e35}\u{e21}",
        "Accent Color": "\u{e2a}\u{e35}",
        "Selected": "\u{e40}\u{e25}\u{e37}\u{e2d}\u{e01}\u{e2d}\u{e22}\u{e39}\u{e48}",
        "Show color choices": "\u{e41}\u{e2a}\u{e14}\u{e07}\u{e2a}\u{e35}\u{e17}\u{e35}\u{e48}\u{e40}\u{e25}\u{e37}\u{e2d}\u{e01}",
        "Hide color choices": "\u{e0b}\u{e48}\u{e2d}\u{e19}\u{e2a}\u{e35}\u{e17}\u{e35}\u{e48}\u{e40}\u{e25}\u{e37}\u{e2d}\u{e01}",
        "Language": "\u{e20}\u{e32}\u{e29}\u{e32}",
        "Maintenance": "\u{e01}\u{e32}\u{e23}\u{e08}\u{e31}\u{e14}\u{e01}\u{e32}\u{e23}",
        "App Updates": "\u{e2d}\u{e31}\u{e1b}\u{e40}\u{e14}\u{e15}\u{e41}\u{e2d}\u{e1b}",
        "Installed version": "\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}\u{e0a}\u{e31}\u{e19}\u{e17}\u{e35}\u{e48}\u{e15}\u{e34}\u{e14}\u{e15}\u{e31}\u{e49}\u{e07}",
        "Check for Updates": "\u{e15}\u{e23}\u{e27}\u{e08}\u{e2b}\u{e32}\u{e01}\u{e32}\u{e23}\u{e2d}\u{e31}\u{e1b}\u{e40}\u{e14}\u{e15}",
        "Checking for updates…": "\u{e01}\u{e33}\u{e25}\u{e31}\u{e07}\u{e15}\u{e23}\u{e27}\u{e08}\u{e2a}\u{e2d}\u{e1a}\u{e01}\u{e32}\u{e23}\u{e2d}\u{e31}\u{e1b}\u{e40}\u{e14}\u{e15}…",
        "Download Update": "\u{e14}\u{e32}\u{e27}\u{e19}\u{e4c}\u{e42}\u{e2b}\u{e25}\u{e14}\u{e2d}\u{e31}\u{e1b}\u{e40}\u{e14}\u{e15}",
        "Update available: %@": "\u{e21}\u{e35}\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}\u{e0a}\u{e31}\u{e19}\u{e43}\u{e2b}\u{e21}\u{e48}: %@",
        "No newer release available. Latest version: %@": "\u{e44}\u{e21}\u{e48}\u{e21}\u{e35}\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}\u{e0a}\u{e31}\u{e19}\u{e43}\u{e2b}\u{e21}\u{e48} \u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}\u{e0a}\u{e31}\u{e19}\u{e25}\u{e48}\u{e32}\u{e2a}\u{e38}\u{e14}: %@",
        "Unable to check for updates: %@": "\u{e15}\u{e23}\u{e27}\u{e08}\u{e2a}\u{e2d}\u{e1a}\u{e01}\u{e32}\u{e23}\u{e2d}\u{e31}\u{e1b}\u{e40}\u{e14}\u{e15}\u{e44}\u{e21}\u{e48}\u{e2a}\u{e33}\u{e40}\u{e23}\u{e47}\u{e08}: %@",
        "Anisette Server Settings": "\u{e40}\u{e0b}\u{e34}\u{e23}\u{e4c}\u{e1f}\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c} Anisette",
        "Configuration Mode": "โหมดการตั้งค่า",
        "Server List": "รายการเซิร์ฟเวอร์",
        "Custom": "กำหนดเอง",
        "Auto": "อัตโนมัติ",
        "Custom Serial Number must contain exactly 10 letters and numbers, including at least one of each, with no special characters.": "Serial Number แบบกำหนดเองต้องมีตัวอักษรและตัวเลขรวม 10 ตัว โดยมีอย่างน้อยอย่างละ 1 ตัว และห้ามใช้อักขระพิเศษ",
        "Use exactly 10 letters and numbers, including at least one of each. Special characters are not allowed.": "ใช้ตัวอักษรและตัวเลขรวม 10 ตัว โดยมีอย่างน้อยอย่างละ 1 ตัว และห้ามใช้อักขระพิเศษ",
        "Server": "เซิร์ฟเวอร์",
        "Refresh Server List": "รีเฟรชรายการเซิร์ฟเวอร์",
        "Loading Server List": "กำลังโหลดรายการเซิร์ฟเวอร์",
        "No servers are loaded. Refresh the list to try again.": "ยังไม่ได้โหลดเซิร์ฟเวอร์ กดรีเฟรชรายการเพื่อลองอีกครั้ง",
        "Server List Mode Help": "เลือกรายการเซิร์ฟเวอร์ทางการ แล้ว Client Info และ User Agent จะซิงค์จากเซิร์ฟเวอร์ที่เลือก",
        "Custom Anisette Mode Help": "กำหนด Server URL, Client Info และ User Agent เองทั้งหมด",
        "The official server list URL is invalid.": "ที่อยู่รายการเซิร์ฟเวอร์ทางการไม่ถูกต้อง",
        "Unable to load server list (HTTP %d).": "โหลดรายการเซิร์ฟเวอร์ไม่สำเร็จ (HTTP %d)",
        "The server list has no usable HTTPS servers.": "รายการนี้ไม่มีเซิร์ฟเวอร์ HTTPS ที่ใช้งานได้",
        "No active anisette server URL configured.": "ยังไม่ได้กำหนดที่อยู่ Anisette server",
        "Anisette server URL must use HTTP or HTTPS.": "ที่อยู่ Anisette server ต้องใช้ HTTP หรือ HTTPS",
        "Anisette server client_info request failed (HTTP %d).": "ขอ client_info จาก Anisette server ไม่สำเร็จ (HTTP %d)",
        "Anisette server response is missing client_info or user_agent.": "คำตอบจาก Anisette server ไม่มี client_info หรือ user agent",
        "Anisette server returned invalid client_info or user_agent values.": "Anisette server ส่งค่า client_info หรือ user agent ที่ไม่ถูกต้อง",
        "Custom Anisette client info and user agent must not be empty.": "Client Info และ User Agent แบบกำหนดเองต้องไม่เว้นว่าง",
        "Email": "\u{e2d}\u{e35}\u{e40}\u{e21}\u{e25}",
        "Import": "\u{e19}\u{e33}\u{e40}\u{e02}\u{e49}\u{e32}",
        "Apple ID": "Apple ID",
        "Verification Code": "\u{e23}\u{e2b}\u{e31}\u{e2a}\u{e22}\u{e37}\u{e19}\u{e22}\u{e31}\u{e19}",
        "Continue": "\u{e14}\u{e33}\u{e40}\u{e19}\u{e34}\u{e19}\u{e01}\u{e32}\u{e23}\u{e15}\u{e48}\u{e2d}",
        "Debugging": "\u{e02}\u{e49}\u{e2d}\u{e21}\u{e39}\u{e25}\u{e27}\u{e34}\u{e19}\u{e34}\u{e08}\u{e09}\u{e31}\u{e22}",
        "Choose Team": "\u{e40}\u{e25}\u{e37}\u{e2d}\u{e01}\u{e17}\u{e35}\u{e21}",
        "Light": "\u{e2a}\u{e27}\u{e48}\u{e32}\u{e07}",
        "Dark": "\u{e21}\u{e37}\u{e14}",
        "English": "\u{e2d}\u{e31}\u{e07}\u{e01}\u{e24}\u{e29}",
        "Thai": "\u{e44}\u{e17}\u{e22}",
        "Sign in": "\u{e40}\u{e02}\u{e49}\u{e32}\u{e2a}\u{e39}\u{e48}\u{e23}\u{e30}\u{e1a}\u{e1a}",
        "Import SideStore Account": "\u{e19}\u{e33}\u{e40}\u{e02}\u{e49}\u{e32}\u{e1a}\u{e31}\u{e0d}\u{e0a}\u{e35} SideStore",
        "Clean Up Keychain": "\u{e25}\u{e49}\u{e32}\u{e07}\u{e02}\u{e49}\u{e2d}\u{e21}\u{e39}\u{e25} Keychain",
        "Server URL": "\u{e17}\u{e35}\u{e48}\u{e2d}\u{e22}\u{e39}\u{e48}\u{e40}\u{e0b}\u{e34}\u{e23}\u{e4c}\u{e1f}\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}",
        "Client Info": "\u{e02}\u{e49}\u{e2d}\u{e21}\u{e39}\u{e25}\u{e44}\u{e04}\u{e25}\u{e40}\u{e2d}\u{e19}\u{e15}\u{e4c}",
        "User Agent": "User Agent",
        "Fetch From Anisette Server": "\u{e14}\u{e36}\u{e07}\u{e02}\u{e49}\u{e2d}\u{e21}\u{e39}\u{e25}\u{e08}\u{e32}\u{e01} Anisette server",
        "Team ID": "Team ID",
        "Password": "\u{e23}\u{e2b}\u{e31}\u{e2a}\u{e1c}\u{e48}\u{e32}\u{e19}",
        "Cancel": "\u{e22}\u{e01}\u{e40}\u{e25}\u{e34}\u{e01}",
        "OK": "\u{e15}\u{e01}\u{e25}\u{e07}",
        "Error": "\u{e02}\u{e49}\u{e2d}\u{e1c}\u{e34}\u{e14}\u{e1e}\u{e25}\u{e32}\u{e14}",
        "Info": "\u{e02}\u{e49}\u{e2d}\u{e21}\u{e39}\u{e25}",
        "Copy App IDs": "\u{e04}\u{e31}\u{e14}\u{e25}\u{e2d}\u{e01} App ID \u{e17}\u{e31}\u{e49}\u{e07}\u{e2b}\u{e21}\u{e14}",
        "Copied App IDs": "\u{e04}\u{e31}\u{e14}\u{e25}\u{e2d}\u{e01} App ID \u{e41}\u{e25}\u{e49}\u{e27}",
        "Copy Response": "\u{e04}\u{e31}\u{e14}\u{e25}\u{e2d}\u{e01} response",
        "No server response": "\u{e22}\u{e31}\u{e07}\u{e44}\u{e21}\u{e48}\u{e21}\u{e35}\u{e01}\u{e32}\u{e23}\u{e15}\u{e2d}\u{e1a}\u{e01}\u{e25}\u{e31}\u{e1a}\u{e08}\u{e32}\u{e01}\u{e40}\u{e0b}\u{e34}\u{e23}\u{e4c}\u{e1f}\u{e40}\u{e27}\u{e2d}\u{e23}\u{e4c}",
        "Please Login First": "กรุณาเข้าสู่ระบบก่อน",
        "Reason:": "สาเหตุ:",
        "Suggestion:": "คำแนะนำ:",
        "Domain:": "โดเมน:",
        "Code:": "รหัส:",
        "Underlying:": "ข้อผิดพลาดที่เกิดจาก:",
        "Provisioning profile": "โปรไฟล์ provisioning",
        "Entitlement": "สิทธิ์",
        "Automatic sign-in completed without a valid session.": "เข้าสู่ระบบอัตโนมัติแล้ว แต่ยังไม่มีเซสชันที่ใช้งานได้",
        "Apple returned a provisioning profile for a different App ID.": "Apple ส่ง provisioning profile ของ App ID อื่นกลับมา",
        "No App ID was found. Are you logged into the wrong account?": "ไม่พบ App ID อาจเข้าสู่ระบบผิดบัญชีหรือไม่",
        "The remove request completed, but the downloaded provisioning profile still includes Increased Memory Limit. Refresh the profile and check again.": "ส่งคำขอลบแล้ว แต่ provisioning profile ที่ดาวน์โหลดมายังมี Increased Memory Limit อยู่ โปรดรีเฟรชโปรไฟล์แล้วตรวจอีกครั้ง",
        "The remove request completed, but the provisioning profile status could not be checked: ": "ส่งคำขอลบแล้ว แต่ตรวจสถานะ provisioning profile ไม่ได้: ",
        "Increased Memory Limit is removed from the provisioning profile. Please reinstall this app for the change to take effect.": "นำ Increased Memory Limit ออกจาก provisioning profile แล้ว โปรดติดตั้งแอปใหม่เพื่อให้การเปลี่ยนแปลงมีผล",
        "This action could not be completed due to possible environment mismatch.": "\u{e14}\u{e33}\u{e40}\u{e19}\u{e34}\u{e19}\u{e01}\u{e32}\u{e23}\u{e44}\u{e21}\u{e48}\u{e44}\u{e14}\u{e49} \u{e40}\u{e19}\u{e37}\u{e48}\u{e2d}\u{e07}\u{e08}\u{e32}\u{e01}\u{e2a}\u{e20}\u{e32}\u{e1e}\u{e41}\u{e27}\u{e14}\u{e25}\u{e49}\u{e2d}\u{e21}\u{e2d}\u{e32}\u{e08}\u{e44}\u{e21}\u{e48}\u{e15}\u{e23}\u{e07}\u{e01}\u{e31}\u{e19}",
        "File Password": "\u{e23}\u{e2b}\u{e31}\u{e2a}\u{e44}\u{e1f}\u{e25}\u{e4c}",
        "SideStore Account": "\u{e1a}\u{e31}\u{e0d}\u{e0a}\u{e35} SideStore",
        "(no App ID activity yet)": "(ยังไม่มีกิจกรรมของ App ID)",
        "(no sign-in logs yet)": "(ยังไม่มีบันทึกการเข้าสู่ระบบ)",
        "(none loaded)": "(ยังไม่ได้โหลดข้อมูล)",
        "Anisette client info:": "ข้อมูลไคลเอนต์ Anisette:",
        "Anisette server:": "เซิร์ฟเวอร์ Anisette:",
        "Anisette user agent:": "User Agent ของ Anisette:",
        "Provisioning Serial Number": "Serial Number สำหรับ provisioning",
        "Auto-generated synthetic serial": "สร้าง serial สังเคราะห์อัตโนมัติ",
        "Serial Number": "Serial Number",
        "Auto Generated": "สร้างอัตโนมัติ",
        "Enter Manually": "กรอกเอง",
        "Fetch": "ดึงข้อมูล",
        "Please exit the app to finish cleanup.": "ล้างข้อมูลแล้ว โปรดออกจากแอปเพื่อดำเนินการให้เสร็จ",
        "This will clear app data except Serial Number and Apple ID credentials, then close the app.": "การดำเนินการนี้จะล้างข้อมูลแอปทั้งหมด ยกเว้น Serial Number และ Apple ID/รหัสผ่าน แล้วปิดแอป",
        "Provisioning serial is sent to Apple. Leave blank to generate and reuse a synthetic serial.": "Serial Number นี้จะส่งไปยัง Apple เว้นว่างเพื่อสร้างและใช้ serial สังเคราะห์ค่าเดิมซ้ำ",
        "App ID activity": "กิจกรรมของ App ID",
        "App:": "แอป:",
        "Apple ID:": "Apple ID:",
        "Bundle ID:": "Bundle ID:",
        "Congratulations! Increased Memory Limit has been enabled for this App ID! Please reinstall this app for the change to take effect.": "สำเร็จ! เปิดใช้งานสิทธิ์เพิ่มขีดจำกัดหน่วยความจำสำหรับ App ID นี้แล้ว โปรดติดตั้งแอปนี้ใหม่เพื่อให้การเปลี่ยนแปลงมีผล",
        "Diagnostics": "การวินิจฉัย",
        "Get More Ram diagnostics": "ข้อมูลการวินิจฉัย Get More Ram",
        "GrandSlam app name:": "ชื่อแอป GrandSlam:",
        "GrandSlam bundle ID:": "Bundle ID ของ GrandSlam:",
        "If you use SideStore and are already signed in, please also try exporting SideStore Account from SideStore settings and import it here to sign in. SideStore 0.6.4+ required.": "หากคุณใช้ SideStore และเข้าสู่ระบบอยู่แล้ว ให้ลองส่งออกบัญชี SideStore จากหน้าการตั้งค่าของ SideStore แล้วนำเข้าที่นี่เพื่อเข้าสู่ระบบ (ต้องใช้ SideStore เวอร์ชัน 0.6.4 ขึ้นไป)",
        "Increased Memory Limit has NOT been enabled for this App ID.": "ยังไม่ได้เปิดใช้งานสิทธิ์เพิ่มขีดจำกัดหน่วยความจำสำหรับ App ID นี้",
        "iOS:": "iOS:",
        "Not entered": "ยังไม่ได้กรอก",
        "Not signed in": "ยังไม่ได้เข้าสู่ระบบ",
        "Team ID:": "Team ID:",
        "This SideStore account file is encrypted. Enter the file password you chose while exporting it from SideStore.": "ไฟล์บัญชี SideStore นี้ได้รับการเข้ารหัส โปรดกรอกรหัสผ่านไฟล์ที่คุณตั้งไว้ขณะส่งออกจาก SideStore",
    ] }
    
    func localizeWithFormat(_ arguments: CVarArg...) -> String{
        String.localizedStringWithFormat(self.loc, arguments)
    }
    
}

class SharedModel: ObservableObject {
    @Published var isLogin = false
    @AppStorage("AnisetteConfigMode") var anisetteConfigMode = "serverList"
    @AppStorage("AnisetteServer") var anisetteServerURL = "https://ani.jkcoxson.com"
    @AppStorage("AnisetteClientInfo") var anisetteClientInfo = "<MacBookPro13,3> <Mac OS X;10.12.6;16G29> <com.apple.AuthKit/1 (com.apple.akd/1.0)>"
    @AppStorage("AnisetteUA") var anisetteUA = "akd/1.0 CFNetwork/811.5.4 Darwin/16.7.0"
    @AppStorage("AnisetteSerialMode") var anisetteSerialMode = "auto"
    @AppStorage("AnisetteSerialNumber") var anisetteSerialNumber = ""
    @AppStorage("AnisetteSyntheticSerialNumber") private var anisetteSyntheticSerialNumber = ""
    @AppStorage("AnisetteProvisioningServer") var anisetteProvisioningServer = ""
    var anisetteHeader: AnisetteRequestHeaders?
    var isValidCustomSerialNumber: Bool {
        let serial = anisetteSerialNumber
        guard serial.count == 10 else { return false }
        let characters = Array(serial)
        return characters.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
            && characters.contains(where: { $0.isLetter })
            && characters.contains(where: { $0.isNumber })
    }
    var resolvedAnisetteSerialNumber: String {
        let configuredSerial = anisetteSerialNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        if anisetteSerialMode == "manual", isValidCustomSerialNumber {
            return configuredSerial
        }

        if anisetteSyntheticSerialNumber.isEmpty {
            let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
            anisetteSyntheticSerialNumber = String((0..<10).compactMap { _ in alphabet.randomElement() })
        }
        return anisetteSyntheticSerialNumber
    }
    @Published var session: Session? {
        didSet { Keychain.shared.developerPortalSessionData = Self.encode(session) }
    }
    @Published var account: Account? {
        didSet { Keychain.shared.developerPortalAccountData = Self.encode(account) }
    }
    @Published var team: Team? {
        didSet { Keychain.shared.developerPortalTeamData = Self.encode(team) }
    }

    init() {
        let keychain = Keychain.shared
        session = Self.decode(Session.self, from: keychain.developerPortalSessionData)
        account = Self.decode(Account.self, from: keychain.developerPortalAccountData)
        team = Self.decode(Team.self, from: keychain.developerPortalTeamData)
        isLogin = session != nil && account != nil && team != nil
    }

    private static func encode<Value: Encodable>(_ value: Value?) -> Data? {
        guard let value else { return nil }
        return try? JSONEncoder().encode(value)
    }

    private static func decode<Value: Decodable>(_ type: Value.Type, from data: Data?) -> Value? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

class DataManager {
    static let shared = DataManager()
    let model = SharedModel()

    /// Apply the spelling expected by GrandSlam while retaining the server's
    /// Anisette device and OS identity.
    static func normalizedAnisetteClientInfo(_ clientInfo: String) -> String {
        clientInfo.replacingOccurrences(of: "<macOS;", with: "<Mac OS X;")
    }

    static func normalizedAnisetteUserAgent(_ userAgent: String) -> String {
        userAgent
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

        let model = DataManager.shared.model
        if model.anisetteConfigMode == "serverList" {
            // Client info and user agent are tied to the selected v3 server. Refresh
            // them before provisioning to avoid stale identity headers after a change.
            let clientInfoURL = url.appendingPathComponent("v3").appendingPathComponent("client_info")
            var clientInfoRequest = URLRequest(url: clientInfoURL)
            clientInfoRequest.timeoutInterval = 15
            clientInfoRequest.cachePolicy = .reloadIgnoringLocalCacheData
            let (clientInfoData, clientInfoResponse) = try await URLSession.shared.data(for: clientInfoRequest)
            guard let httpResponse = clientInfoResponse as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                let status = (clientInfoResponse as? HTTPURLResponse)?.statusCode ?? -1
                throw NSError(domain: "AnisetteServer", code: status, userInfo: [
                    NSLocalizedDescriptionKey: String(format: "Anisette server client_info request failed (HTTP %d).".loc, status)
                ])
            }
            guard let clientInfoJSON = try JSONSerialization.jsonObject(with: clientInfoData) as? [String: Any],
                  let clientInfo = (clientInfoJSON["client_info"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !clientInfo.isEmpty,
                  let userAgent = (clientInfoJSON["user_agent"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !userAgent.isEmpty else {
                throw NSError(domain: "AnisetteServer", code: -2, userInfo: [
                    NSLocalizedDescriptionKey: "Anisette server returned invalid client_info or user_agent values.".loc
                ])
            }
            let compatibleClientInfo = normalizedAnisetteClientInfo(clientInfo)
            let compatibleUserAgent = normalizedAnisetteUserAgent(userAgent)
            model.anisetteClientInfo = compatibleClientInfo
            model.anisetteUA = compatibleUserAgent
            if compatibleClientInfo != clientInfo || compatibleUserAgent != userAgent {
                await logger?("Using the compatible AuthKit client profile for Apple sign-in.\n")
            }
            await logger?("Fetched current Anisette client info\n")
        } else {
            let customClientInfo = model.anisetteClientInfo.trimmingCharacters(in: .whitespacesAndNewlines)
            let customUserAgent = model.anisetteUA.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !customClientInfo.isEmpty, !customUserAgent.isEmpty else {
                throw NSError(domain: "AnisetteServer", code: -2, userInfo: [
                    NSLocalizedDescriptionKey: "Custom Anisette client info and user agent must not be empty."
                ])
            }
            model.anisetteClientInfo = customClientInfo
            model.anisetteUA = customUserAgent
            await logger?("Using custom Anisette client info and user agent.\n")
        }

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
            $0.serialNumber = DataManager.shared.model.resolvedAnisetteSerialNumber
            $0.clientInfo = DataManager.shared.model.anisetteClientInfo
            $0.userAgent = DataManager.shared.model.anisetteUA
        }
        DataManager.shared.model.anisetteHeader = headers

        func fetchProvisioningData(existingAdiBlob: Data?) async throws -> (data: AnisetteData, newAdiBlob: Data?) {
            let maximumAttempts = 3
            var attempt = 1

            while true {
                do {
                    return try await manager.fetchAnisetteData(
                        identifier: identifier,
                        existingAdiBlob: existingAdiBlob,
                        headers: headers
                    )
                } catch {
                    guard !Task.isCancelled,
                          attempt < maximumAttempts,
                          let urlError = error as? URLError,
                          [
                            URLError.Code.networkConnectionLost,
                            .timedOut,
                            .cannotConnectToHost,
                            .notConnectedToInternet
                          ].contains(urlError.code) else {
                        throw error
                    }

                    let delaySeconds = attempt
                    await logger?("Anisette provisioning network error (\(urlError.code.rawValue)). Retrying in \(delaySeconds)s (attempt \(attempt + 1)/\(maximumAttempts)).\n")
                    try await Task.sleep(nanoseconds: UInt64(delaySeconds) * 1_000_000_000)
                    attempt += 1
                }
            }
        }

        do {
            result = try await fetchProvisioningData(existingAdiBlob: savedBlob)
            
        } catch SideSign.AnisetteError.badServerResponse(_, let payload)
            where savedBlob != nil && payload.contains("-45061") && !Task.isCancelled {
            await logger?("Anisette provisioning expired. Retrying…\n")
            keychain.adiPb = nil
            result = try await fetchProvisioningData(existingAdiBlob: nil)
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
            lines.append(description.loc)
        } else {
            let nsError = self as NSError
            lines.append(nsError.localizedDescription.loc)
        }
        
        if let failureReason = localizedError?.failureReason, !failureReason.isEmpty {
            lines.append("Reason:".loc + " \(failureReason.loc)")
        }
        
        if let recoverySuggestion = localizedError?.recoverySuggestion, !recoverySuggestion.isEmpty {
            lines.append("Suggestion:".loc + " \(recoverySuggestion.loc)")
        }
        
        let nsError = self as NSError
        if nsError.domain != NSCocoaErrorDomain || nsError.code != 0 {
            lines.append("Domain:".loc + " \(nsError.domain)")
            lines.append("Code:".loc + " \(nsError.code)")
        }
        
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error {
            lines.append("Underlying:".loc + " \(underlying.detailedDescription)")
        }
        
        return lines.joined(separator: "\n")
    }
}
