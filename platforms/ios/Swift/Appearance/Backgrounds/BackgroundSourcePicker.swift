// BackgroundSourcePicker.swift — Photos/Files picker modifier for backgrounds
// SPDX-License-Identifier: GPL-3.0+

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

enum BackgroundAssetRole: String, CaseIterable, Identifiable {
    case primary, landscape
    var id: String { rawValue }
}

struct BackgroundSourcePicker: ViewModifier {
    @ObservedObject var observationHub = ObservationHub.shared
    @Binding var isPresented: Bool
    let role: BackgroundAssetRole
    let existingAsset: () -> BackgroundAsset?
    let onImport: (BackgroundAsset?) -> Void

    @State private var showPhotoPicker = false
    @State private var showFilePicker = false
    @State private var showLargeFileWarning = false
    @State private var showLoadError = false

    @State private var pendingFileURL: URL?

    private var settings: SettingsStore { SettingsStore.shared }
    private var currentAsset: BackgroundAsset? { existingAsset() }

    func body(content: Content) -> some View {
        content
            .controllerPrompt(dialogTitle, isPresented: $isPresented, actions: sourceActions)
            .modifier(
    IOS15BackgroundPickerModifier(isPresented: $showPhotoPicker) { url in
        guard let url else { return }
        handleFileImport(.success([url]))
    }
)
.modifier(
    IOS16BackgroundPhotoPicker(isPresented: $showPhotoPicker) { data, ext in
        guard let data else { showLoadError = true; return }
        Task { @MainActor in
            do {
                let replacing = currentAsset
                let asset = try await Task.detached(priority: .userInitiated) {
                    try BackgroundStorage.importData(data, fileExtension: ext, replacing: replacing)
                }.value
                onImport(asset)
            } catch {
                showLoadError = true
            }
        }
    }
)
.fileImporter(isPresented: $showFilePicker, allowedContentTypes: [.image, .audiovisualContent], allowsMultipleSelection: false) { handleFileImport($0) }
            .controllerPrompt(
                settings.localized("Large Background File"),
                isPresented: $showLargeFileWarning,
                message: settings.localized("This background file is very large and may affect performance or battery life."),
                actions: [
                    .init(title: settings.localized("Cancel"), isCancel: true) { cleanupPendingFile() },
                    .init(title: settings.localized("Import Anyway")) { importPendingFileURL() },
                ]
            )
            .controllerPrompt(
                settings.localized("Background image could not be loaded."),
                isPresented: $showLoadError,
                actions: [.ok]
            )
    }

    private var sourceActions: [ControllerPrompt.Action] {
        var actions: [ControllerPrompt.Action] = [
            .cancel,
            .init(title: settings.localized("Choose from Photos")) { showPhotoPicker = true },
            .init(title: settings.localized("Choose from Files")) { showFilePicker = true },
        ]
        if currentAsset != nil {
            actions.append(.init(title: settings.localized("Remove"), isDestructive: true) { onImport(nil) })
        }
        return actions
    }

    private var dialogTitle: String {
        switch role {
        case .primary: return settings.localized("Library Background")
        case .landscape: return settings.localized("Landscape Background")
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            if BackgroundStorage.isLarge(url) { pendingFileURL = url; showLargeFileWarning = true } else { importFile(url) }
        case .failure(let error):
            if !isUserCancelled(error) { showLoadError = true }
        }
    }


    private func isIOS15TemporaryBackground(_ url: URL) -> Bool {
        let temporaryDirectory =
            FileManager.default.temporaryDirectory.standardizedFileURL

        let parentDirectory =
            url.deletingLastPathComponent().standardizedFileURL

        return parentDirectory == temporaryDirectory
            && url.lastPathComponent.hasPrefix("armsx2-ios15-background-")
    }

    private func cleanupPendingFile() {
        if let url = pendingFileURL,
           isIOS15TemporaryBackground(url) {
            try? FileManager.default.removeItem(at: url)
        }

        pendingFileURL = nil
    }
    private func importPendingFileURL() {
        guard let url = pendingFileURL else { return }
        importFile(url)
        pendingFileURL = nil
    }

    private func importFile(_ url: URL) {
        Task { @MainActor in
            do {
                let replacing = currentAsset
                let asset = try await Task.detached(priority: .userInitiated) {
                    let isPickerTemporary =
                        url.deletingLastPathComponent().standardizedFileURL
                        == FileManager.default.temporaryDirectory.standardizedFileURL
                        && url.lastPathComponent.hasPrefix("armsx2-ios15-background-")

                    defer {
                        if isPickerTemporary {
                            try? FileManager.default.removeItem(at: url)
                        }
                    }

                    let accessing = url.startAccessingSecurityScopedResource()
                    defer { if accessing { url.stopAccessingSecurityScopedResource() } }
                    return try BackgroundStorage.importFile(from: url, replacing: replacing)
                }.value
                onImport(asset)
            } catch {
                showLoadError = true
                NSLog("[ARMSX2 Background] file import failed: %@", error.localizedDescription)
            }
        }
    }

    private func isUserCancelled(_ error: Error) -> Bool {
        let ns = error as NSError
        return ns.domain == "NSCocoaErrorDomain" && ns.code == 3072
    }
}
