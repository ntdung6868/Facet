// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

@MainActor
struct LockScreenTool: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var design = LockScreenDesign()
    @State private var keypad = true
    @State private var photo: PhotosPickerItem?
    @StateObject private var themeImport = KeypadThemeImportSession(log: { message in
        FacetLog.shared.append("[KeypadImport] \(message)")
    })
    @State private var busy = false
    @State private var name = ""
    @State private var items: [LockScreenLibrary.Item] = []
    @State private var selected: (id: UUID, design: LockScreenDesign)?
    @State private var deleting: LockScreenLibrary.Item?
    @State private var export: TemporaryExport?
    @State private var errorText: String?
    @State private var confirmReset = false
    @State private var confirmProfile = false
    @State private var confirmKeypadApply = false
    @State private var confirmKeypadRestore = false
    @State private var systemKeypad: KeypadThemeStore.Snapshot?
    @State private var systemKeypadMessage = ""
    @State private var artworkName = ""
    @State private var showKeypadDetails = false
    @State private var showPreviewOptions = false
    @State private var showSaveEditor = false
    private let library = LockScreenLibrary()

    private var pixels: CGSize { UIScreen.main.nativeBounds.size }
    private var height: CGFloat { 390 * max(pixels.width, pixels.height) / min(pixels.width, pixels.height) }

    var body: some View {
        Form {
            Section {
                Picker(L("Preview"), selection: $keypad) {
                    Text(L("Keypad artwork")).tag(true)
                    Text(L("Wallpaper")).tag(false)
                }
                .pickerStyle(.segmented)
            } footer: {
                Text(verbatim: "\(Brand.name) \(Brand.version) (\(Brand.build))").font(.caption2)
            }
            if keypad {
                systemKeypadControls
                keypadPreviewOptions
            } else {
                preview
                systemFootnoteNotice
                footnote
                appearance
                output
            }
            collection
            Section {
                Button(role: .destructive) { confirmReset = true } label: {
                    Label(L("Reset editor"), systemImage: "arrow.counterclockwise")
                }
                .accessibilityIdentifier("lockscreen-reset-button")
                .confirmationDialog(L("Discard the current design?"), isPresented: $confirmReset) {
                    Button(L("Reset editor"), role: .destructive) {
                        design = LockScreenDesign()
                        selected = nil
                        name = ""
                        artworkName = ""
                        systemKeypadMessage = ""
                        themeImport.clearFeedback()
                    }
                } message: { Text(L("Saved themes and installed profiles are unchanged.")) }
            }
        }
        .disabled(busy || themeImport.isWorking)
        .overlay { if busy { ProgressView().padding().background(.regularMaterial, in: Capsule()) } }
        .navigationTitle(L("Lock Screen"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .onChange(of: photo) { selection in
            guard let selection else { return }
            perform {
                defer { photo = nil }
                guard let bytes = try await selection.loadTransferable(type: Data.self) else {
                    throw DesignError.photo
                }
                design.photo = try await Task.detached { try ThemeImages.thumbnail(bytes) }.value
            }
        }
        .onReceive(themeImport.$output) { output in
            guard let output, themeImport.acknowledge(output.id) else { return }
            design.digits = output.digits
            name = output.title
            artworkName = output.filename
            systemKeypadMessage = ""
            selected = nil
            keypad = true
        }
        .sheet(item: $themeImport.presentation) { presentation in
            KeypadThemePicker(session: themeImport, attempt: presentation.id)
                .disabled(false)
                .onDisappear {
                    themeImport.pickerDismissed(attempt: presentation.id)
                }
        }
        .sheet(item: $export) { ShareSheet(export: $0) }
        .alert(Brand.name, isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button(L("OK"), role: .cancel) {}
        } message: { Text(errorText ?? "") }
    }

    private var preview: some View {
        Section {
            artworkPreview
                .frame(maxWidth: .infinity)
        } header: { Text(L("Preview")) }
        footer: {
            Text(L("The clock is a preview. Check text placement in the iOS wallpaper editor."))
        }
    }

    private var artworkPreview: some View {
        let previewHeight: CGFloat = keypad ? 210 : 270
        return LockScreenArtwork(design: design, height: height, keypad: keypad, preview: true)
            .scaleEffect(previewHeight / height)
            .frame(width: 390 * previewHeight / height, height: previewHeight)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(keypad ? L("Keypad preview") : L("Wallpaper") + " " + design.message)
    }

    @ViewBuilder private var keypadPreview: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 16) {
                artworkPreview.frame(maxWidth: .infinity)
                currentArtwork
            }
        } else {
            HStack(alignment: .center, spacing: 18) {
                artworkPreview
                currentArtwork
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var currentArtwork: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Current artwork"))
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(verbatim: design.digits.isEmpty ? L("No theme selected")
                 : (artworkName.isEmpty ? L("Imported keypad theme") : artworkName))
                .font(.headline).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("keypad-theme-title")
            Label(String(format: L("%d of 10 key images"), design.digits.count),
                  systemImage: design.digits.count == 10 ? "checkmark.circle.fill" : "circle.dashed")
                .font(.subheadline)
                .foregroundStyle(design.digits.count == 10 ? Color.green : Color.secondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L("Key images"))
                .accessibilityValue(String(design.digits.count))
                .accessibilityIdentifier("keypad-preview-count")
            Text(L("Importing updates this preview. Apply below to change the system keypad."))
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !design.digits.isEmpty {
                Button(role: .destructive) {
                    design.digits = []
                    artworkName = ""
                    systemKeypadMessage = ""
                    themeImport.clearFeedback()
                } label: {
                    Label(L("Remove imported keys"), systemImage: "xmark.circle")
                        .frame(minHeight: 44, alignment: .leading)
                }
                .font(.footnote).buttonStyle(.borderless)
                .accessibilityIdentifier("keypad-remove-button")
            }
        }
    }

    private var footnote: some View {
        Section {
            TextField(L("Your message"), text: $design.footnote, axis: .vertical)
                .lineLimit(1...4)
                .onChange(of: design.footnote) { value in
                    design.footnote = String(value.prefix(LockScreenDesign.limit))
                }
            if !design.message.isEmpty {
                Slider(value: $design.position, in: 0.67...0.89) {
                    Text(L("Text position"))
                } minimumValueLabel: { Image(systemName: "arrow.up") }
                  maximumValueLabel: { Image(systemName: "arrow.down") }
            }
        } header: {
            HStack {
                Text(L("Wallpaper message"))
                Spacer()
                Text(verbatim: "\(design.footnote.count)/\(LockScreenDesign.limit)").monospacedDigit()
            }
        } footer: {
            Text(L("Anyone can see this message while your phone is locked."))
        }
    }

    private var systemFootnoteNotice: some View {
        Section {
            Label(L("System footnote editing unavailable"), systemImage: "info.circle")
            Text(L("Direct system footnote editing is unavailable with the current access method. Wallpaper text is part of the exported image."))
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var appearance: some View {
        Section(L("Appearance")) {
            appearanceControls
        }
    }

    @ViewBuilder private var appearanceControls: some View {
        HStack(spacing: 12) {
            ForEach(LockScreenDesign.Palette.allCases, id: \.self) { palette in
                Button {
                    design.palette = palette
                    design.photo = nil
                } label: {
                    VStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(LinearGradient(colors: palette.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(height: 48)
                            .overlay {
                                if design.photo == nil && design.palette == palette {
                                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.white)
                                }
                            }
                        Text(L(palette.rawValue)).font(.caption)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(design.photo == nil && design.palette == palette ? .isSelected : [])
            }
        }
        PhotosPicker(selection: $photo, matching: .images) {
            Label(L("Choose a photo"), systemImage: "photo.on.rectangle")
        }
        if !keypad || design.digits.isEmpty { Toggle(L("Bold text"), isOn: $design.bold) }
    }

    private var keypadPreviewOptions: some View {
        Section {
            DisclosureGroup(isExpanded: $showPreviewOptions) {
                Toggle(L("Small keys"), isOn: $design.smallKeys)
                appearanceControls
            } label: {
                Label(L("Preview appearance only"), systemImage: "paintpalette")
            }
        } footer: {
            Text(L("These options change the preview only. Applied artwork keeps the system key sizes and background."))
        }
    }

    @ViewBuilder private var importStatus: some View {
        switch themeImport.phase {
        case .idle:
            EmptyView()
        case .choosing:
            Text(L("Choose a .passthm or ZIP file in Files."))
                .font(.footnote).foregroundStyle(.secondary)
        case .reading:
            HStack {
                ProgressView()
                Text(L("Reading selected theme…"))
            }.font(.footnote)
        case .decoding:
            HStack {
                ProgressView()
                Text(L("Checking 0–9 key images…"))
            }.font(.footnote)
        case .succeeded:
            Label(String(format: L("Imported 10 keys from %@."), themeImport.filename),
                  systemImage: "checkmark.circle.fill")
                .font(.footnote).foregroundStyle(.green)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(format: L("Imported 10 keys from %@."), themeImport.filename))
                .accessibilityIdentifier("keypad-import-success")
        case .cancelled:
            Text(L("Theme import cancelled."))
                .font(.footnote).foregroundStyle(.secondary)
        case .failed:
            VStack(alignment: .leading, spacing: 5) {
                Label(L("Theme import failed"), systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                Text(themeImport.failureMessage).textSelection(.enabled)
            }
            .font(.footnote)
            .accessibilityIdentifier("keypad-import-error")
        }
    }

    private var systemKeypadControls: some View {
        Section {
            importStep
            keypadPreview
            checkStep
            applyStep
            if !operationSummary.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label(L("Last result"), systemImage: "info.circle")
                        .font(.subheadline.weight(.semibold))
                    Text(operationSummary).font(.footnote).textSelection(.enabled)
                }
            }
            Button { confirmKeypadRestore = true } label: {
                Label(L("Restore saved key artwork"), systemImage: "arrow.uturn.backward")
            }
            .accessibilityIdentifier("keypad-restore-button")
                .confirmationDialog(L("Restore the saved system key images?"), isPresented: $confirmKeypadRestore) {
                Button(L("Restore saved key artwork")) { restoreSystemKeypad() }
            }
            if systemKeypad != nil || !systemKeypadMessage.isEmpty { keypadDiagnostics }
        } header: { Text(L("System keypad artwork")) }
        footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(L("Apply uses existing system image files and their sizes. A complete imported 0–9 theme and a successful check are required. Verify the result on your Lock Screen after applying."))
                Text(L("The first backup saves the artwork already on this device, including a theme applied by another app."))
            }
        }
    }

    private var importStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            workflowStep(1, title: L("Choose artwork"), complete: design.digits.count == 10)
            Button {
                themeImport.present(diagnosticContext: "\(Brand.name) \(Brand.version) build=\(Brand.build)")
            } label: {
                Label(L("Import keypad theme"), systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered).controlSize(.large)
            .accessibilityIdentifier("keypad-import-button")
            importStatus
            Text(L("Import a ZIP or .passthm with a complete 0–9 keypad. TelephonyUI themes are supported."))
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var checkStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            workflowStep(2, title: L("Check this device"), complete: systemKeypad?.canApply == true)
            Button {
                perform {
                    systemKeypad = nil
                    systemKeypadMessage = ""
                    do {
                        let snapshot = try await Task.detached { try KeypadThemeStore.shared.inspect() }.value
                        systemKeypad = snapshot
                        systemKeypadMessage = String(format: L("Found %d keypad images in %d folders."),
                                                    snapshot.targetCount, snapshot.directories.count)
                    } catch {
                        systemKeypadMessage = error.localizedDescription
                        throw error
                    }
                }
            } label: {
                Label(L("Check system keypad"), systemImage: "checkmark.shield")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered).controlSize(.large)
            .accessibilityIdentifier("keypad-check-button")
            if let systemKeypad {
                Label(foundKeypadSummary, systemImage: systemKeypad.canApply ? "checkmark.circle.fill" : "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(systemKeypad.canApply ? Color.green : Color.secondary)
                if !systemKeypad.canApply {
                    Text(L("The system keypad needs attention. Open Diagnostics for details."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } else {
                Text(L("Check this device before applying artwork."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var applyStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            workflowStep(3, title: L("Apply artwork"))
            Button { confirmKeypadApply = true } label: {
                Label(L("Apply imported key artwork"), systemImage: "checkmark.circle")
                    .font(.headline).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .disabled(design.digits.count != 10 || systemKeypad?.canApply != true)
            .accessibilityIdentifier("keypad-apply-button")
            .confirmationDialog(L("Apply artwork to the system keypad?"), isPresented: $confirmKeypadApply) {
                Button(L("Apply imported key artwork")) { applySystemKeypad() }
            } message: {
                Text(L("Facet will back up the existing key images, replace their artwork, and read the files back to verify the write."))
            }
            Text(applyReadiness).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func workflowStep(_ number: Int, title: String, complete: Bool = false) -> some View {
        HStack(spacing: 10) {
            Group {
                if complete { Image(systemName: "checkmark") }
                else { Text(verbatim: String(number)) }
            }
            .font(.caption.weight(.bold))
            .frame(width: 28, height: 28)
            .foregroundStyle(complete ? Color.green : Color.accentColor)
            .background((complete ? Color.green : Color.accentColor).opacity(0.12), in: Circle())
            .accessibilityHidden(true)
            Text(title).font(.headline)
        }
        .accessibilityAddTraits(.isHeader)
    }

    private var applyReadiness: String {
        if design.digits.count != 10 { return L("Import a complete 0–9 theme to enable Apply.") }
        guard let systemKeypad else { return L("Check the system keypad to enable Apply.") }
        guard systemKeypad.canApply else { return L("Resolve the check results before applying. See Diagnostics.") }
        return L("Ready to back up and replace the existing key artwork.")
    }

    private var foundKeypadSummary: String {
        guard let systemKeypad else { return "" }
        return String(format: L("Found %d keypad images in %d folders."),
                      systemKeypad.targetCount, systemKeypad.directories.count)
    }

    private var operationSummary: String {
        guard systemKeypadMessage != foundKeypadSummary else { return "" }
        // Keep result and skipped-file counts visible; full paths live below.
        return systemKeypadMessage.split(separator: "\n")
            .prefix { !String($0).trimmingCharacters(in: .whitespaces).hasPrefix("/") }
            .joined(separator: "\n")
    }

    private var keypadDiagnostics: some View {
        DisclosureGroup(isExpanded: $showKeypadDetails) {
            VStack(alignment: .leading, spacing: 12) {
                if !systemKeypadMessage.isEmpty { Text(systemKeypadMessage) }
                if let systemKeypad {
                    if !systemKeypad.directories.isEmpty {
                        Text(systemKeypad.directories.joined(separator: "\n"))
                            .font(.caption.monospaced())
                    }
                    if !systemKeypad.issues.isEmpty {
                        Text(systemKeypad.issues.joined(separator: "\n\n"))
                    }
                }
            }
            .font(.footnote).foregroundStyle(.secondary)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Label(L("Diagnostics"), systemImage: "doc.text.magnifyingglass")
        }
        .accessibilityIdentifier("keypad-diagnostics")
    }

    private func applySystemKeypad() {
        let digits = design.digits
        perform {
            let report = try await Task.detached { try KeypadThemeStore.shared.apply(digits: digits) }.value
            systemKeypadMessage = String(format: L("Wrote and verified %d key images. Check the appearance on your Lock Screen."), report.fileCount)
            systemKeypad = try? await Task.detached { try KeypadThemeStore.shared.inspect() }.value
        }
    }

    private func restoreSystemKeypad() {
        perform {
            let report = try await Task.detached { try KeypadThemeStore.shared.restore() }.value
            systemKeypadMessage = String(format: L("Restored and verified %d saved key images."), report.fileCount)
            if !report.skippedPaths.isEmpty {
                systemKeypadMessage += "\n" + String(format: L("Skipped %d missing cache files. Their backups were kept."), report.skippedPaths.count)
                systemKeypadMessage += "\n" + report.skippedPaths.joined(separator: "\n")
            }
            systemKeypad = try? await Task.detached { try KeypadThemeStore.shared.inspect() }.value
        }
    }

    @ViewBuilder private var output: some View {
        Section {
            Button {
                perform {
                    let data = try LockScreenArtwork.wallpaper(design, pixels: pixels)
                    export = try TemporaryExport(data: data, name: "Facet-Wallpaper.png")
                }
            } label: {
                Label(L("Export wallpaper"), systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
        } footer: {
            Text(L("Save the image, then select it in Settings → Wallpaper. The message is part of the image."))
        }
        Section {
            Button(L("Export footnote profile")) { confirmProfile = true }
                .disabled(design.message.isEmpty)
                .confirmationDialog(L("Export a Lock Screen Message profile?"), isPresented: $confirmProfile) {
                    Button(L("Export footnote profile")) {
                        perform {
                            export = try TemporaryExport(data: design.profile(), name: "Facet-Footnote.mobileconfig")
                        }
                    }
                } message: {
                    Text(L("Only the message is included. Exporting does not install the profile."))
                }
        } header: { Text(L("Supervised devices only")) }
        footer: {
            Text(L("iOS allows one Lock Screen Message profile. Review it with your administrator. Remove the profile to undo it."))
        }
    }

    private var collection: some View {
        Section {
            DisclosureGroup(isExpanded: $showSaveEditor) {
                TextField(L("Theme name"), text: $name)
                    .onChange(of: name) { name = String($0.prefix(48)) }
                    .submitLabel(.done)
                    .accessibilityIdentifier("lockscreen-theme-name")
                Button {
                    let snapshot = design, title = name, store = library
                    perform {
                        let item = try await Task.detached { try store.save(snapshot, name: title) }.value
                        await reload()
                        selected = (item.id, design)
                        if !design.digits.isEmpty { artworkName = item.name }
                        name = ""
                        showSaveEditor = false
                    }
                } label: {
                    Label(L("Save as new theme"), systemImage: "square.and.arrow.down")
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("lockscreen-save-button")
            } label: {
                Label(L("Save current design"), systemImage: "plus.circle")
            }
            .accessibilityIdentifier("lockscreen-save-editor")
            if items.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "square.stack").font(.title2).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(L("No saved themes yet")).font(.subheadline.weight(.semibold))
                        Text(L("Save the current design to reuse it later."))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }
            ForEach(items) { item in
                Button {
                    let store = library
                    perform {
                        design = try await Task.detached { try store.load(item) }.value
                        name = item.name
                        artworkName = item.name
                        systemKeypadMessage = ""
                        selected = (item.id, design)
                        themeImport.clearFeedback()
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "square.stack.fill")
                            .foregroundStyle(Color.accentColor)
                            .accessibilityHidden(true)
                        Text(verbatim: item.name).foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        if selected?.id == item.id && selected?.design == design {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        }
                    }
                }
                .accessibilityIdentifier("lockscreen-saved-\(item.id.uuidString)")
                .accessibilityValue(selected?.id == item.id && selected?.design == design ? L("Selected") : "")
                .swipeActions {
                    Button(L("Delete"), role: .destructive) { deleting = item }
                }
            }
        } header: { Text(L("Theme library")) }
        footer: { Text(L("Saved themes include the message and images on this device. Swipe left to delete.")) }
        .confirmationDialog(L("Delete saved theme?"), isPresented: Binding(
            get: { deleting != nil }, set: { if !$0 { deleting = nil } }
        ), presenting: deleting) { item in
            Button(L("Delete"), role: .destructive) {
                perform {
                    try library.delete(item)
                    if selected?.id == item.id { selected = nil }
                    await reload()
                }
            }
        } message: { item in Text(verbatim: item.name) }
    }

    private func reload() async {
        let store = library
        do { items = try await Task.detached { try store.list() }.value }
        catch { errorText = error.localizedDescription }
    }

    private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        guard !busy, !themeImport.isBusy else { return }
        busy = true
        Task {
            defer { busy = false }
            do { try await operation() }
            catch { errorText = error.localizedDescription }
        }
    }
}

/// Request an app-local document copy and immediately hand it to the import
/// session. Some Files providers
/// report an undeclared .passthm as an item rather than public.data, so filter the
/// extension and archive contents after selection instead of disabling the file.
@MainActor
private struct KeypadThemePicker: UIViewControllerRepresentable {
    let session: KeypadThemeImportSession
    let attempt: UUID

    func makeCoordinator() -> Coordinator { Coordinator(session: session, attempt: attempt) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.allowsMultipleSelection = false
        picker.shouldShowFileExtensions = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let session: KeypadThemeImportSession
        private let attempt: UUID
        private var completed = false

        init(session: KeypadThemeImportSession, attempt: UUID) {
            self.session = session
            self.attempt = attempt
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard !completed else { return }
            completed = true
            session.select(urls, attempt: attempt)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            guard !completed else { return }
            completed = true
            session.cancel(attempt: attempt)
        }
    }
}
