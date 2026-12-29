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
    @AppStorage("appTheme") private var appTheme = "light"
    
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
        .background(appTheme == "black" ? Color.black : Color(uiColor: .systemGroupedBackground))
        .alert("Error".loc, isPresented: $errorShow){
            Button("OK".loc, action: {
            })
        } message: {
            Text(errorInfo)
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
            errorInfo = error.detailedDescription
            errorShow = true
        }

    }
    
    func check() async {
        do {
            let isEnabled = try await viewModel.check()
            if isEnabled {
                infoInfo = "Congratulations🎉! Increased Memory Limit has been enabled for this App ID! Please reinstall this app for the change to take effect."
                infoShow = true
            } else {
                infoInfo = "Increased Memory Limit has NOT been enabled for this App ID."
                infoShow = true
            }
            
        } catch {
            errorInfo = error.detailedDescription
            errorShow = true
        }
    }
}


struct AppIDView : View {
    @StateObject var viewModel : AppIDViewModel
    @State private var appIDsCopied = false
    @AppStorage("appTheme") private var appTheme = "light"
    
    @State private var errorShow = false
    @State private var errorInfo = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    ForEach(viewModel.appIDs, id: \.self) { appID in
                        NavigationLink {
                            AppIDEditView(viewModel: appID)
                        } label: {
                            Text(appID.bundleID)
                        }
                    }
                } header: {
                    Text("App IDs".loc)
                }
                
                Section {
                    Button("Refresh".loc) {
                        Task { await refreshButtonClicked() }
                    }
                }
            }
            .alert("Error", isPresented: $errorShow){
                Button("OK".loc, action: {
                })
            } message: {
                Text(errorInfo)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIPasteboard.general.string = viewModel.appIDs.map(\.bundleID).joined(separator: "\n")
                        appIDsCopied = true
                    } label: {
                        Label(appIDsCopied ? "Copied App IDs".loc : "Copy App IDs".loc,
                              systemImage: appIDsCopied ? "checkmark" : "doc.on.doc")
                            .labelStyle(.iconOnly)
                    }
                    .disabled(viewModel.appIDs.isEmpty)
                    .accessibilityLabel(appIDsCopied ? "Copied App IDs".loc : "Copy App IDs".loc)
                }
            }
            .scrollContentBackground(.hidden)
            .background(appTheme == "black" ? Color.black : Color(uiColor: .systemGroupedBackground))
        }
        .navigationTitle("App IDs".loc)
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    func refreshButtonClicked() async {
        do {
            try await viewModel.fetchAppIDs()
        } catch {
            errorInfo = error.detailedDescription
            errorShow = true
        }
    }
}
