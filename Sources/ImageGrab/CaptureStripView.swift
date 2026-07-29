import AppKit
import SwiftUI

/// Dark glass shelf for recent captures. The cards are the same component used
/// by the menu-bar library, so hover and drag behaviour stay visually aligned.
struct CaptureStripView: View {
    @ObservedObject var viewModel: PopoverViewModel
    var onClose: () -> Void
    var onEditingChanged: (Bool) -> Void = { _ in }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            HStack(spacing: DesignTokens.Spacing.medium) {
                Label(
                    "Drag a capture out, or copy its path",
                    systemImage: "camera.viewfinder"
                )
                .font(DesignTokens.Typography.label)
                .foregroundStyle(DesignTokens.Colors.secondaryLabel)
                .frame(
                    width: DesignTokens.Size.stripHintWidth,
                    alignment: .leading
                )

                if viewModel.entries.isEmpty {
                    Text("No captures yet")
                        .font(DesignTokens.Typography.label)
                        .foregroundStyle(DesignTokens.Colors.secondaryLabel)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DesignTokens.Spacing.medium) {
                            ForEach(viewModel.entries, id: \.id) { entry in
                                CaptureStripTile(
                                    viewModel: viewModel,
                                    entry: entry,
                                    onEditingChanged: onEditingChanged
                                )
                            }
                        }
                        .padding(.trailing, DesignTokens.Spacing.xxLarge)
                    }
                }
            }
            .padding(DesignTokens.Spacing.large)

            Button(action: onClose) {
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
            .padding(DesignTokens.Spacing.small)
            .help("Close (Esc)")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .background(DesignTokens.Colors.surface0)
        .clipShape(BottomRoundedRectangle(radius: DesignTokens.Radius.panel))
        .overlay(
            BottomRoundedRectangle(radius: DesignTokens.Radius.panel)
                .stroke(
                    DesignTokens.Colors.hairline,
                    lineWidth: DesignTokens.Size.hairline
                )
        )
        .environment(\.colorScheme, .dark)
        .tint(DesignTokens.Colors.accent)
    }
}

private struct CaptureStripTile: View {
    @ObservedObject var viewModel: PopoverViewModel
    let entry: CaptureEntry
    var onEditingChanged: (Bool) -> Void = { _ in }

    @State private var thumbnail: NSImage?
    @State private var copied = false
    @State private var isDragging = false
    @State private var isEditingName = false
    @State private var draftName = ""
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            ThumbCard(
                image: thumbnail,
                width: DesignTokens.Size.stripCardWidth,
                height: DesignTokens.Size.stripCardHeight,
                radius: DesignTokens.Radius.card,
                isSelected: false,
                isLifted: isDragging,
                copySucceeded: copied,
                onPreview: { viewModel.showQuickView(for: entry) },
                onCopy: copyPath,
                onSelect: nil,
                onRename: startRename
            )
            .onDrag {
                isDragging = true
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + DesignTokens.Motion.dragLiftHold
                ) {
                    isDragging = false
                }
                return viewModel.makeDragProvider(for: entry)
            }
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
                .background(DesignTokens.Colors.surface1)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.thumbnail))
                .padding(DesignTokens.Spacing.xSmall)
            }
        }
        .task(id: entry.filename) {
            thumbnail = await viewModel.thumbnailImage(for: entry)
        }
    }

    private var name: String {
        (entry.filename as NSString).deletingPathExtension
    }

    private func copyPath() {
        viewModel.copyPath(for: entry)
        copied = true
        DispatchQueue.main.asyncAfter(
            deadline: .now() + DesignTokens.Motion.copyFeedback
        ) {
            copied = false
        }
    }

    private func startRename() {
        draftName = name
        isEditingName = true
        onEditingChanged(true)
        DispatchQueue.main.async {
            nameFieldFocused = true
        }
    }

    private func commitRename() {
        let proposed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !proposed.isEmpty,
           proposed != name,
           !viewModel.rename(id: entry.id, to: proposed) {
            NSSound.beep()
        }
        finishEditing()
    }

    private func cancelRename() {
        draftName = ""
        finishEditing()
    }

    private func finishEditing() {
        isEditingName = false
        nameFieldFocused = false
        onEditingChanged(false)
    }
}

private struct BottomRoundedRectangle: Shape {
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - radius),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}
