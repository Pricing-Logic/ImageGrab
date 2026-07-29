import AppKit
import SwiftUI
import UniformTypeIdentifiers

public struct ImageGrabPopoverView: View {
    public enum Layout: Sendable {
        case popover
        case panel
    }

    @ObservedObject var viewModel: PopoverViewModel
    let layout: Layout
    let onClose: () -> Void

    @State private var copiedID: UUID?
    @State private var copiedTextID: UUID?
    @State private var noTextID: UUID?
    @State private var recognizingTextID: UUID?
    @State private var showClearAllConfirm = false
    @State private var selectedIDs: Set<UUID> = []
    @State private var copiedSelection = false
    @State private var clearAllHovered = false

    public init(
        viewModel: PopoverViewModel,
        layout: Layout = .popover,
        onClose: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.layout = layout
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: .zero) {
            header
            hairline

            if viewModel.entries.isEmpty {
                emptyState
            } else {
                captureGrid
            }

            if !selectedIDs.isEmpty {
                selectionBar
                hairline
            }

            footer
        }
        .modifier(LayoutFrame(layout: layout))
        .background(DesignTokens.Colors.surface1)
        .environment(\.colorScheme, .dark)
        .tint(DesignTokens.Colors.accent)
        .onChange(of: viewModel.entries.map(\.id)) { ids in
            selectedIDs.formIntersection(Set(ids))
            if selectedIDs.isEmpty {
                copiedSelection = false
            }
        }
    }

    private var header: some View {
        HStack(spacing: DesignTokens.Spacing.small) {
            Text("ImageGrab")
                .font(DesignTokens.Typography.title)
                .foregroundStyle(DesignTokens.Colors.label)

            Text("\(viewModel.entries.count)")
                .font(DesignTokens.Typography.mono)
                .foregroundStyle(DesignTokens.Colors.secondaryLabel)
                .padding(.horizontal, DesignTokens.Spacing.small)
                .padding(.vertical, DesignTokens.Spacing.xSmall)
                .background(DesignTokens.Colors.surface2)
                .clipShape(Capsule())

            Button {} label: {
                Image(systemName: "info.circle")
                    .font(DesignTokens.Typography.labelMedium)
                    .foregroundStyle(DesignTokens.Colors.secondaryLabel)
            }
            .buttonStyle(.plain)
            .help("Ctrl+Cmd+G: region capture\nOpt+G: legacy region capture\nOpt+Cmd+G: full screen capture")

            Spacer()

            Button {
                viewModel.togglePopoverPinned()
            } label: {
                Image(systemName: viewModel.isPopoverPinned ? "pin.fill" : "pin")
                    .font(DesignTokens.Typography.labelMedium)
                    .foregroundStyle(
                        viewModel.isPopoverPinned
                            ? DesignTokens.Colors.accent
                            : DesignTokens.Colors.secondaryLabel
                    )
                    .frame(
                        width: DesignTokens.Size.iconButton,
                        height: DesignTokens.Size.iconButton
                    )
                    .background(
                        viewModel.isPopoverPinned
                            ? DesignTokens.Colors.surface2Hover
                            : DesignTokens.Colors.clear
                    )
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .help(
                viewModel.isPopoverPinned
                    ? "Sticky on: ImageGrab stays open until you close it"
                    : "Keep ImageGrab open while dragging multiple captures"
            )

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(DesignTokens.Typography.labelMedium)
                    .foregroundStyle(DesignTokens.Colors.secondaryLabel)
                    .frame(
                        width: DesignTokens.Size.iconButton,
                        height: DesignTokens.Size.iconButton
                    )
            }
            .buttonStyle(.plain)
            .help("Hide ImageGrab")
        }
        .padding(.horizontal, DesignTokens.Spacing.medium)
        .frame(height: DesignTokens.Size.popoverHeaderHeight)
    }

    private var emptyState: some View {
        VStack(spacing: DesignTokens.Spacing.small) {
            Image(systemName: "camera.viewfinder")
                .font(DesignTokens.Typography.title)
                .foregroundStyle(DesignTokens.Colors.secondaryLabel)
            Text("No captures yet")
                .font(DesignTokens.Typography.body)
                .foregroundStyle(DesignTokens.Colors.secondaryLabel)
            Text("Press Ctrl+Cmd+G for region or Opt+Cmd+G for full screen")
                .font(DesignTokens.Typography.label)
                .foregroundStyle(DesignTokens.Colors.secondaryLabel)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(DesignTokens.Spacing.large)
    }

    private var captureGrid: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, spacing: DesignTokens.Spacing.medium) {
                ForEach(viewModel.entries) { entry in
                    captureCell(entry)
                }
            }
            .padding(DesignTokens.Spacing.large)
        }
        .scrollIndicators(.automatic)
    }

    private var selectionBar: some View {
        HStack(spacing: DesignTokens.Spacing.small) {
            Text("\(selectedIDs.count) selected")
                .font(DesignTokens.Typography.label)
                .foregroundStyle(DesignTokens.Colors.secondaryLabel)

            Spacer()

            Button {
                selectedIDs.removeAll()
                copiedSelection = false
            } label: {
                Image(systemName: "xmark")
                    .font(DesignTokens.Typography.labelMedium)
                    .foregroundStyle(DesignTokens.Colors.secondaryLabel)
                    .frame(
                        width: DesignTokens.Size.iconButton,
                        height: DesignTokens.Size.iconButton
                    )
                    .background(DesignTokens.Colors.surface2)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .help("Clear selection")

            Button {
                copySelectedCaptures()
            } label: {
                Label(
                    copiedSelection ? "Copied" : "Copy All",
                    systemImage: copiedSelection ? "checkmark" : "doc.on.clipboard"
                )
                .font(DesignTokens.Typography.labelMedium)
                .foregroundStyle(DesignTokens.Colors.label)
                .padding(.horizontal, DesignTokens.Spacing.medium)
                .frame(height: DesignTokens.Size.iconButton)
                .background(DesignTokens.Colors.accent)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .help("Copy selected captures so they can be pasted")
        }
        .padding(.horizontal, DesignTokens.Spacing.medium)
        .padding(.vertical, DesignTokens.Spacing.small)
    }

    private var footer: some View {
        HStack(spacing: DesignTokens.Spacing.small) {
            Button {
                viewModel.openFolder()
            } label: {
                Label("Open Folder", systemImage: "folder")
                    .font(DesignTokens.Typography.label)
            }
            .buttonStyle(.plain)
            .help("Open captures folder")

            Button {
                viewModel.repeatLastRegion()
            } label: {
                Image(systemName: "repeat")
                    .font(DesignTokens.Typography.labelMedium)
                    .foregroundStyle(
                        viewModel.canRepeatLastRegion
                            ? DesignTokens.Colors.accent
                            : DesignTokens.Colors.secondaryLabel
                    )
                    .frame(
                        width: DesignTokens.Size.iconButton,
                        height: DesignTokens.Size.iconButton
                    )
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canRepeatLastRegion)
            .help(
                viewModel.canRepeatLastRegion
                    ? "Repeat last selected region"
                    : "Select a region once to enable repeat capture"
            )

            Menu {
                ForEach(CaptureDelay.allCases) { option in
                    Button {
                        viewModel.captureDelay = option
                    } label: {
                        if viewModel.captureDelay == option {
                            Label(option.label, systemImage: "checkmark")
                        } else {
                            Text(option.label)
                        }
                    }
                }
            } label: {
                Label(viewModel.captureDelay.label, systemImage: "timer")
                    .font(DesignTokens.Typography.label)
                    .foregroundStyle(
                        viewModel.captureDelay == .none
                            ? DesignTokens.Colors.secondaryLabel
                            : DesignTokens.Colors.accent
                    )
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Delay before the next capture begins")

            Spacer()

            Button {
                if viewModel.entries.count > DesignTokens.Behavior.clearAllConfirmationThreshold {
                    showClearAllConfirm = true
                } else {
                    viewModel.clearAll()
                }
            } label: {
                Text("Clear All")
                    .font(DesignTokens.Typography.label)
                    .foregroundStyle(
                        clearAllHovered
                            ? DesignTokens.Colors.destructive
                            : DesignTokens.Colors.secondaryLabel
                    )
            }
            .buttonStyle(.plain)
            .onHover { clearAllHovered = $0 }
            .help("Delete all captures")
            .confirmationDialog(
                "Delete all captures?",
                isPresented: $showClearAllConfirm,
                titleVisibility: .visible
            ) {
                Button("Clear All", role: .destructive) {
                    viewModel.clearAll()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action cannot be undone.")
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.medium)
        .frame(height: DesignTokens.Size.popoverFooterHeight)
    }

    private var hairline: some View {
        Rectangle()
            .fill(DesignTokens.Colors.hairline)
            .frame(height: DesignTokens.Size.hairline)
    }

    private var gridColumns: [GridItem] {
        switch layout {
        case .popover:
            return [
                GridItem(.fixed(DesignTokens.Size.popoverGridCardWidth)),
                GridItem(.fixed(DesignTokens.Size.popoverGridCardWidth))
            ]
        case .panel:
            return [GridItem(.fixed(DesignTokens.Size.panelGridCardWidth))]
        }
    }

    @ViewBuilder
    private func captureCell(_ entry: CaptureEntry) -> some View {
        CaptureCell(
            entry: entry,
            viewModel: viewModel,
            cardWidth: layout == .popover
                ? DesignTokens.Size.popoverGridCardWidth
                : DesignTokens.Size.panelGridCardWidth,
            isCopied: copiedID == entry.id,
            isTextCopied: copiedTextID == entry.id,
            isNoText: noTextID == entry.id,
            isRecognizingText: recognizingTextID == entry.id,
            isSelected: selectedIDs.contains(entry.id),
            onCopy: { copyPath(for: entry) },
            onCopyText: { copyText(for: entry) },
            onQuickView: { viewModel.showQuickView(for: entry) },
            onEdit: { viewModel.editAnnotations(for: entry) },
            onToggleSelected: { toggleSelection(for: entry) },
            onDelete: {
                selectedIDs.remove(entry.id)
                viewModel.delete(id: entry.id)
            },
            onRename: { newName in viewModel.rename(id: entry.id, to: newName) }
        )
    }

    private func toggleSelection(for entry: CaptureEntry) {
        if selectedIDs.contains(entry.id) {
            selectedIDs.remove(entry.id)
        } else {
            selectedIDs.insert(entry.id)
        }
        copiedSelection = false
    }

    private func copySelectedCaptures() {
        let selectedEntries = viewModel.entries.filter { selectedIDs.contains($0.id) }
        guard viewModel.copyImages(for: selectedEntries) else { return }

        copiedSelection = true
        DispatchQueue.main.asyncAfter(
            deadline: .now() + DesignTokens.Motion.copyFeedback
        ) {
            copiedSelection = false
        }
    }

    private func copyPath(for entry: CaptureEntry) {
        viewModel.copyPath(for: entry)
        copiedID = entry.id
        DispatchQueue.main.asyncAfter(
            deadline: .now() + DesignTokens.Motion.copyFeedback
        ) {
            if copiedID == entry.id {
                copiedID = nil
            }
        }
    }

    private func copyText(for entry: CaptureEntry) {
        guard recognizingTextID == nil else { return }
        recognizingTextID = entry.id
        copiedTextID = nil
        noTextID = nil

        Task {
            let success = await viewModel.copyText(for: entry)
            recognizingTextID = nil
            if success {
                copiedTextID = entry.id
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + DesignTokens.Motion.ocrFeedback
                ) {
                    if copiedTextID == entry.id {
                        copiedTextID = nil
                    }
                }
            } else {
                noTextID = entry.id
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + DesignTokens.Motion.ocrFeedback
                ) {
                    if noTextID == entry.id {
                        noTextID = nil
                    }
                }
            }
        }
    }
}

private struct LayoutFrame: ViewModifier {
    let layout: ImageGrabPopoverView.Layout

    func body(content: Content) -> some View {
        switch layout {
        case .popover:
            content.frame(
                width: DesignTokens.Size.popoverWidth,
                height: DesignTokens.Size.popoverHeight
            )
        case .panel:
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct CaptureCell: View {
    let entry: CaptureEntry
    let viewModel: PopoverViewModel
    let cardWidth: CGFloat
    let isCopied: Bool
    let isTextCopied: Bool
    let isNoText: Bool
    let isRecognizingText: Bool
    let isSelected: Bool
    let onCopy: () -> Void
    let onCopyText: () -> Void
    let onQuickView: () -> Void
    let onEdit: () -> Void
    let onToggleSelected: () -> Void
    let onDelete: () -> Void
    let onRename: (String) -> Bool

    @State private var thumbnail: NSImage?
    @State private var imageDimensions: NSSize?
    @State private var showDeleteConfirm = false
    @State private var isEditingName = false
    @State private var draftName = ""
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.small) {
            ThumbCard(
                image: thumbnail,
                width: cardWidth,
                height: DesignTokens.Size.gridCardHeight,
                radius: DesignTokens.Radius.card,
                isSelected: isSelected,
                isLifted: false,
                copySucceeded: isCopied,
                onPreview: onQuickView,
                onCopy: onCopy,
                onSelect: onToggleSelected,
                onRename: startRename,
                onCopyText: onCopyText,
                onEditAnnotations: onEdit,
                isRecognizingText: isRecognizingText,
                textCopySucceeded: isTextCopied,
                textCopyFailed: isNoText
            )
            .onDrag { viewModel.makeDragProvider(for: entry) }
            .help("Drag to insert this capture")

            if isEditingName {
                HStack(spacing: DesignTokens.Spacing.xSmall) {
                    TextField("", text: $draftName, onCommit: commitRename)
                        .textFieldStyle(.plain)
                        .font(DesignTokens.Typography.mono)
                        .focused($nameFieldFocused)
                        .onExitCommand(perform: cancelRename)
                    Button(action: cancelRename) {
                        Image(systemName: "xmark")
                            .font(DesignTokens.Typography.labelMedium)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, DesignTokens.Spacing.small)
                .frame(height: DesignTokens.Size.renameFieldHeight)
                .background(DesignTokens.Colors.surface2)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.thumbnail))
            } else {
                Text(humanizedLabel)
                    .font(DesignTokens.Typography.label)
                    .foregroundStyle(DesignTokens.Colors.secondaryLabel)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .contextMenu {
            Button {
                onQuickView()
            } label: {
                Label("Preview", systemImage: "eye")
            }
            Button {
                onCopy()
            } label: {
                Label("Copy Path", systemImage: "doc.on.doc")
            }
            Button {
                onCopyText()
            } label: {
                Label("Copy Text", systemImage: "text.viewfinder")
            }
            .disabled(isRecognizingText)
            Button {
                onEdit()
            } label: {
                Label("Edit Annotations", systemImage: "scribble.variable")
            }
            Button {
                let path = viewModel.fullPath(for: entry)
                NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "")
            } label: {
                Label("Reveal in Finder", systemImage: "folder")
            }
            Button {
                startRename()
            } label: {
                Label("Rename", systemImage: "pencil")
            }
            Button {
                onToggleSelected()
            } label: {
                Label(
                    isSelected ? "Deselect" : "Select",
                    systemImage: isSelected ? "checkmark.square.fill" : "square"
                )
            }
            Divider()
            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .confirmationDialog(
            "Delete this capture?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
        .task(id: entry.filename) {
            thumbnail = await viewModel.thumbnailImage(for: entry)
            let source = NSImage(contentsOfFile: viewModel.fullPath(for: entry))
            if let cgImage = source?.cgImage(
                forProposedRect: nil,
                context: nil,
                hints: nil
            ) {
                imageDimensions = NSSize(
                    width: cgImage.width,
                    height: cgImage.height
                )
            }
        }
    }

    private var humanizedLabel: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        let relative = formatter.localizedString(for: entry.capturedAt, relativeTo: Date())
        guard let imageDimensions else {
            return relative
        }
        return "\(relative) · \(Int(imageDimensions.width))×\(Int(imageDimensions.height))"
    }

    private func startRename() {
        draftName = (entry.filename as NSString).deletingPathExtension
        isEditingName = true
        DispatchQueue.main.async {
            nameFieldFocused = true
        }
    }

    private func commitRename() {
        let proposed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = (entry.filename as NSString).deletingPathExtension
        guard !proposed.isEmpty, proposed != current else {
            cancelRename()
            return
        }
        if !onRename(proposed) {
            NSSound.beep()
        }
        isEditingName = false
        nameFieldFocused = false
    }

    private func cancelRename() {
        isEditingName = false
        nameFieldFocused = false
        draftName = ""
    }
}
