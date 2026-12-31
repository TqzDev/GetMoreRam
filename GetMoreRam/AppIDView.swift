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
    
    @State private var errorShow = false
    @State private var errorInfo = ""
    
    @State private var infoShow = false
    @State private var infoInfo = ""
    @State private var responseCopied = false
    
    var body: some View {
        Form {
            Section {
                Button {
                    Task { await addIncreasedMemoryLimit() }
                } label: {
                    Text("Add Increased Memory Limit".loc)
                }
                Button(role: .destructive) {
                    Task { await removeIncreasedMemoryLimit() }
                } label: {
                    Text("Remove Increased Memory Limit".loc)
                }
                Button {
                    Task { await check() }
                } label: {
                    Text("Check".loc)
                }
            }
            
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Server Response".loc)
                            .font(.headline)
                        Spacer()
                        Button {
                            UIPasteboard.general.string = viewModel.result
                            responseCopied = true
                        } label: {
                            Label(responseCopied ? "Copied".loc : "Copy Response".loc,
                                  systemImage: responseCopied ? "checkmark" : "doc.on.doc")
                                .labelStyle(.iconOnly)
                        }
                        .disabled(viewModel.result.isEmpty)
                        .accessibilityLabel(responseCopied ? "Copied".loc : "Copy Response".loc)
                    }
                    Text(viewModel.result.isEmpty ? "No server response".loc : viewModel.result)
                        .font(.system(.subheadline, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } header: {
                EmptyView()
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground))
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
                infoInfo = "Congratulations🎉! Increased Memory Limit has been enabled for this App ID! Please reinstall this app for the change to take effect.".loc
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
    
    @State private var errorShow = false
    @State private var errorInfo = ""
    @State private var isRefreshing = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ModernTabHeader(
                        title: "App IDs".loc,
                        systemImage: "square.stack.3d.up.fill",
                        trailingText: "\(viewModel.appIDs.count)"
                    )
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section {
                    ForEach(viewModel.appIDs, id: \.self) { appID in
                        NavigationLink {
                            AppIDEditView(viewModel: appID)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "app.badge")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.tint)
                                    .frame(width: 42, height: 42)
                                    .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(appID.appID.name.isEmpty ? appID.bundleID : appID.appID.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text(appID.bundleID)
                                        .font(.footnote.monospaced())
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                        .textSelection(.enabled)
                                }
                                Spacer(minLength: 8)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    HStack {
                        Text("App IDs".loc)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer()
                        Button {
                            Task { await refreshButtonClicked() }
                        } label: {
                            Group {
                                if isRefreshing {
                                    ProgressView()
                                } else {
                                    Label("Refresh".loc, systemImage: "arrow.clockwise")
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.10), in: Capsule())
                        }
                        .disabled(isRefreshing)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .alert("Error".loc, isPresented: $errorShow){
                Button("OK".loc, action: {
                })
            } message: {
                Text(errorInfo.loc)
            }
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .navigationTitle("")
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
