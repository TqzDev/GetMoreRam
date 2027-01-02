//
//  AppIDView.swift
//  GetMoreRam
//
//  Created by s s on 2025/3/15.
//
import SwiftUI
import UIKit

struct AppIDEditView : View {
    @StateObject var viewModel : AppIDModel
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"

    private var accentColor: Color {
        GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent
    }
    
    @State private var errorShow = false
    @State private var errorInfo = ""
    
    @State private var infoShow = false
    @State private var infoInfo = ""
    @State private var responseCopied = false
    
    var body: some View {
        GMRPageContent {
            GMRSectionCard(title: viewModel.appID.name.isEmpty ? "App IDs".loc : viewModel.appID.name, systemImage: "app.badge") {
                GMRValueRow(title: "Bundle ID".loc, value: viewModel.bundleID, monospaced: true)
            }

            GMRSectionCard {
                Button {
                    Task { await addIncreasedMemoryLimit() }
                } label: {
                    Label("Add Increased Memory Limit".loc, systemImage: "plus.circle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(accentColor)

                Button(role: .destructive) {
                    Task { await removeIncreasedMemoryLimit() }
                } label: {
                    Label("Remove Increased Memory Limit".loc, systemImage: "minus.circle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)

                Button {
                    Task { await check() }
                } label: {
                    Label("Check".loc, systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
            }

            GMRSectionCard {
                HStack {
                    Image(systemName: "text.alignleft")
                        .foregroundStyle(accentColor)
                    Text("Server Response".loc)
                        .font(.headline)
                    Spacer(minLength: 0)
                    Button {
                        UIPasteboard.general.string = viewModel.result
                        responseCopied = true
                    } label: {
                        Image(systemName: responseCopied ? "checkmark" : "doc.on.doc")
                            .frame(width: 44, height: 44)
                    }
                    .disabled(viewModel.result.isEmpty)
                    .accessibilityLabel(responseCopied ? "Copied".loc : "Copy Response".loc)
                    .buttonStyle(.bordered)
                    .tint(accentColor)
                }
                Text(viewModel.result.isEmpty ? "No server response".loc : viewModel.result)
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .alert("Error".loc, isPresented: $errorShow){
            Button("OK".loc, action: {
            })
        } message: {
            Text(errorInfo.loc)
        }
        .alert("Info".loc, isPresented: $infoShow){
            Button("OK".loc, action: {
            })
        } message: {
            Text(infoInfo)
        }
        .navigationTitle(viewModel.bundleID)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    func addIncreasedMemoryLimit() async {
        do {
            try await viewModel.addIncreasedMemory()
        } catch {
            errorInfo = error.detailedDescription.loc
            errorShow = true
        }

    }

    func removeIncreasedMemoryLimit() async {
        do {
            try await viewModel.removeIncreasedMemory()
            do {
                let isStillEnabled = try await viewModel.check()
                infoInfo = isStillEnabled
                    ? "The remove request completed, but the downloaded provisioning profile still includes Increased Memory Limit. Refresh the profile and check again.".loc
                    : "Increased Memory Limit is removed from the provisioning profile. Please reinstall this app for the change to take effect.".loc
            } catch {
                infoInfo = "The remove request completed, but the provisioning profile status could not be checked: ".loc + error.detailedDescription
            }
            infoShow = true
        } catch {
            errorInfo = error.detailedDescription.loc
            errorShow = true
        }
    }
    
    func check() async {
        do {
            let isEnabled = try await viewModel.check()
            if isEnabled {
                infoInfo = "Congratulations! Increased Memory Limit has been enabled for this App ID! Please reinstall this app for the change to take effect.".loc
                infoShow = true
            } else {
                infoInfo = "Increased Memory Limit has NOT been enabled for this App ID.".loc
                infoShow = true
            }
            
        } catch {
            errorInfo = error.detailedDescription.loc
            errorShow = true
        }
    }
}


struct AppIDView : View {
    @StateObject var viewModel : AppIDViewModel
    @AppStorage("appAccentColorHex") private var appAccentColorHex = "#607D94"

    private var accentColor: Color {
        GMRDesign.color(hex: appAccentColorHex) ?? GMRDesign.accent
    }
    
    @State private var errorShow = false
    @State private var errorInfo = ""
    @State private var isRefreshing = false
    @State private var didAutomaticallyRefresh = false
    
    var body: some View {
        NavigationStack {
            GMRPageContent {
                if viewModel.appIDs.isEmpty {
                    GMRSectionCard {
                        if isRefreshing && DataManager.shared.model.isLogin {
                            VStack(spacing: GMRDesign.Space.small) {
                                ProgressView()
                                    .controlSize(.large)
                                    .tint(accentColor)
                                Text("Loading...".loc)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, GMRDesign.Space.large)
                        } else {
                            GMREmptyState(
                                title: "App IDs".loc,
                                message: "(none loaded)".loc,
                                systemImage: "square.stack.3d.up"
                            )
                        }
                    }
                } else {
                    ForEach(viewModel.appIDs, id: \.self) { appID in
                        NavigationLink {
                            AppIDEditView(viewModel: appID)
                        } label: {
                            GMRSectionCard {
                                HStack(spacing: GMRDesign.Space.medium) {
                                    Image(systemName: "app.badge")
                                        .font(.title3.weight(.medium))
                                        .foregroundStyle(accentColor)
                                        .frame(width: 44, height: 44)
                                        .background(accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                                    VStack(alignment: .leading, spacing: GMRDesign.Space.xSmall) {
                                        Text(appID.appID.name.isEmpty ? appID.bundleID : appID.appID.name)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                            .layoutPriority(1)
                                            .multilineTextAlignment(.leading)
                                        Text(appID.bundleID)
                                            .font(.system(.footnote, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                            .textSelection(.enabled)
                                    }
                                    Spacer(minLength: 4)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                        .accessibilityHidden(true)
                                }
                            }
                            .contentShape(RoundedRectangle(cornerRadius: GMRDesign.cornerRadius, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("App IDs".loc)
            .navigationBarTitleDisplayMode(.large)
            .task {
                guard !didAutomaticallyRefresh else { return }
                guard DataManager.shared.model.session != nil else { return }
                didAutomaticallyRefresh = true
                await refreshButtonClicked()
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await refreshButtonClicked() }
                    } label: {
                        if isRefreshing {
                            ProgressView()
                        } else {
                            Label("Refresh".loc, systemImage: "arrow.clockwise")
                        }
                    }
                    .disabled(isRefreshing)
                }
            }
            .alert("Error".loc, isPresented: $errorShow){
                Button("OK".loc, action: {
                })
            } message: {
                Text(errorInfo.loc)
            }
        }
    }
    
    func refreshButtonClicked() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            try await viewModel.fetchAppIDs()
        } catch {
            errorInfo = error.detailedDescription
            errorShow = true
        }
    }
}
