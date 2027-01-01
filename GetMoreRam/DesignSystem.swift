import SwiftUI
import UIKit

enum GMRDesign {
    enum Space {
        static let xSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let screen: CGFloat = 20
    }

    static let cornerRadius: CGFloat = 18
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let separator = Color.primary.opacity(0.08)

    static func color(hex: String) -> Color? {
        let normalizedHex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")).uppercased()
        guard normalizedHex.count == 6, let value = UInt32(normalizedHex, radix: 16) else {
            return nil
        }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    static var accent: Color {
        let storedHex = UserDefaults.standard.string(forKey: "appAccentColorHex") ?? "#607D94"
        return color(hex: storedHex) ?? Color(red: 96.0 / 255.0, green: 125.0 / 255.0, blue: 148.0 / 255.0)
    }
}

struct GMRSectionCard<Content: View>: View {
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"
    private let title: String?
    private let systemImage: String?
    private let content: Content

    private var accentColor: Color {
        GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent
    }

    init(
        title: String? = nil,
        systemImage: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: GMRDesign.Space.medium) {
            if let title {
                HStack(spacing: GMRDesign.Space.small) {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(accentColor)
                            .frame(width: 24, height: 24)
                    }
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer(minLength: 0)
                }
            }
            content
        }
        .padding(GMRDesign.Space.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GMRDesign.surface, in: RoundedRectangle(cornerRadius: GMRDesign.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: GMRDesign.cornerRadius, style: .continuous)
                .strokeBorder(GMRDesign.separator, lineWidth: 1)
        }
    }
}

struct GMRValueRow: View {
    let title: String
    let value: String
    var monospaced = false
    var valueColor: Color = .secondary

    var body: some View {
        VStack(alignment: .leading, spacing: GMRDesign.Space.xSmall) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(monospaced ? .system(.footnote, design: .monospaced) : .body)
                .foregroundStyle(valueColor)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct GMREmptyState: View {
    let title: String
    let message: String
    let systemImage: String
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"

    var body: some View {
        VStack(spacing: GMRDesign.Space.small) {
            Image(systemName: systemImage)
                .font(.system(size: 26, weight: .regular))
                .foregroundStyle(GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent)
                .padding(.bottom, GMRDesign.Space.xSmall)
            Text(title)
                .font(.headline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, GMRDesign.Space.large)
        .accessibilityElement(children: .combine)
    }
}

struct GMRPageContent<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: GMRDesign.Space.large) {
                content
            }
            .padding(.horizontal, GMRDesign.Space.screen)
            .padding(.top, GMRDesign.Space.small)
            .padding(.bottom, 32)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(GMRDesign.background)
    }
}
