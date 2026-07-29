import AppKit
import SwiftUI

extension DesignTokens.Colors {
    static let warningNS = NSColor.systemOrange
    static let warning = SwiftUI.Color(nsColor: warningNS)
}

extension DesignTokens.Motion {
    static let ocrFeedback: TimeInterval = 1.2
}

/// A token-styled 28pt capsule icon control used by AppKit surfaces.
final class IconButton: NSButton {
    var isSelectedState = false {
        didSet { updateAppearance() }
    }

    private var isPointerInside = false
    private var symbolName: String

    init(
        symbolName: String,
        accessibilityLabel: String,
        target: AnyObject?,
        action: Selector?
    ) {
        self.symbolName = symbolName
        super.init(frame: NSRect(
            origin: .zero,
            size: NSSize(width: DesignTokens.Size.iconButton, height: DesignTokens.Size.iconButton)
        ))
        self.target = target
        self.action = action
        title = ""
        imagePosition = .imageOnly
        isBordered = false
        wantsLayer = true
        updateCornerRadius()
        setAccessibilityLabel(accessibilityLabel)
        setSymbol(symbolName, accessibilityLabel: accessibilityLabel)
        updateAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        updateCornerRadius()
    }

    func setSymbol(_ name: String, accessibilityLabel: String) {
        symbolName = name
        image = NSImage(systemSymbolName: name, accessibilityDescription: accessibilityLabel)?
            .withSymbolConfiguration(
                .init(pointSize: DesignTokens.Size.iconPoint, weight: .medium)
            )
        setAccessibilityLabel(accessibilityLabel)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
            owner: self
        ))
    }

    override func mouseEntered(with event: NSEvent) {
        isPointerInside = true
        updateAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isPointerInside = false
        updateAppearance()
    }

    override var isEnabled: Bool {
        didSet { updateAppearance() }
    }

    private func updateCornerRadius() {
        layer?.cornerRadius = DesignTokens.Radius.pillFor(bounds)
    }

    private func updateAppearance() {
        alphaValue = isEnabled
            ? DesignTokens.Opacity.full
            : DesignTokens.Opacity.disabled
        layer?.backgroundColor = (
            isSelectedState || isPointerInside
                ? DesignTokens.Colors.surface2HoverNS
                : DesignTokens.Colors.clearNS
        ).cgColor
        contentTintColor = isSelectedState
            ? DesignTokens.Colors.accentNS
            : DesignTokens.Colors.secondaryLabelNS
    }
}

/// Deterministic dark capsule used for the annotation toolbar and transient hints.
final class HUDCapsule: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        appearance = NSAppearance(named: .darkAqua)
        wantsLayer = true
        layer?.backgroundColor = DesignTokens.Colors.capsuleFillNS.cgColor
        updateCornerRadius()
        layer?.borderColor = DesignTokens.Colors.hairlineNS.cgColor
        layer?.borderWidth = DesignTokens.Size.hairline
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        updateCornerRadius()
    }

    private func updateCornerRadius() {
        layer?.cornerRadius = DesignTokens.Radius.pillFor(bounds)
    }
}

private final class SwatchButton: NSButton {
    private let colorLayer = CALayer()
    private let ringLayer = CAShapeLayer()
    let swatchColor: NSColor

    var showsSelection = false {
        didSet { ringLayer.isHidden = !showsSelection }
    }

    init(color: NSColor, target: AnyObject?, action: Selector?) {
        swatchColor = color
        super.init(frame: NSRect(
            origin: .zero,
            size: NSSize(width: DesignTokens.Size.swatchSlot, height: DesignTokens.Size.swatchSlot)
        ))
        self.target = target
        self.action = action
        title = ""
        isBordered = false
        wantsLayer = true

        colorLayer.frame = NSRect(
            x: DesignTokens.Spacing.xSmall,
            y: DesignTokens.Spacing.xSmall,
            width: DesignTokens.Size.swatch,
            height: DesignTokens.Size.swatch
        )
        updateCornerRadius()
        colorLayer.backgroundColor = color.cgColor
        colorLayer.borderColor = DesignTokens.Colors.swatchInnerStrokeNS.cgColor
        colorLayer.borderWidth = DesignTokens.Size.hairline
        layer?.addSublayer(colorLayer)

        let ringInset = DesignTokens.Size.selectionRingOffset
        ringLayer.path = CGPath(
            ellipseIn: bounds.insetBy(dx: ringInset, dy: ringInset),
            transform: nil
        )
        ringLayer.fillColor = DesignTokens.Colors.clearNS.cgColor
        ringLayer.strokeColor = DesignTokens.Colors.accentNS.cgColor
        ringLayer.lineWidth = DesignTokens.Size.selectionRing
        ringLayer.isHidden = true
        layer?.addSublayer(ringLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        updateCornerRadius()
    }

    private func updateCornerRadius() {
        colorLayer.cornerRadius = DesignTokens.Radius.pillFor(colorLayer.bounds)
    }
}

private final class NonHitTestingLabel: NSTextField {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}

/// Palette with legible dark-mode swatches, selected ring, and a final custom well.
final class SwatchPicker: NSView {
    var onColorChanged: ((NSColor) -> Void)?

    private let colors: [NSColor]
    private var swatchButtons: [SwatchButton] = []
    private let colorWell = NSColorWell()
    private let customRingLayer = CAShapeLayer()

    var selectedColor: NSColor {
        didSet { updateSelection() }
    }

    init(
        selectedColor: NSColor,
        colors: [NSColor] = DesignTokens.Colors.annotationPaletteNS,
        swatchToolTipPrefix: String = "Annotation colour",
        customColorToolTip: String = "Choose a custom colour"
    ) {
        self.colors = colors
        self.selectedColor = selectedColor
        let slots = CGFloat(colors.count + 1)
        super.init(frame: NSRect(
            origin: .zero,
            size: NSSize(width: slots * DesignTokens.Size.swatchSlot, height: DesignTokens.Size.swatchSlot)
        ))
        wantsLayer = true

        for (index, color) in colors.enumerated() {
            let button = SwatchButton(color: color, target: self, action: #selector(swatchClicked(_:)))
            button.tag = index
            button.frame.origin.x = CGFloat(index) * DesignTokens.Size.swatchSlot
            button.toolTip = "\(swatchToolTipPrefix) \(index + 1)"
            button.setAccessibilityLabel("\(swatchToolTipPrefix) \(index + 1)")
            addSubview(button)
            swatchButtons.append(button)
        }

        let customSlotX = CGFloat(colors.count) * DesignTokens.Size.swatchSlot
        customRingLayer.path = CGPath(
            ellipseIn: NSRect(
                x: customSlotX + DesignTokens.Size.selectionRingOffset,
                y: DesignTokens.Size.selectionRingOffset,
                width: DesignTokens.Size.swatchSlot
                    - (DesignTokens.Size.selectionRingOffset * 2),
                height: DesignTokens.Size.swatchSlot
                    - (DesignTokens.Size.selectionRingOffset * 2)
            ),
            transform: nil
        )
        customRingLayer.fillColor = DesignTokens.Colors.clearNS.cgColor
        customRingLayer.strokeColor = DesignTokens.Colors.accentNS.cgColor
        customRingLayer.lineWidth = DesignTokens.Size.selectionRing
        customRingLayer.isHidden = true
        layer?.addSublayer(customRingLayer)

        colorWell.frame = NSRect(
            x: customSlotX + DesignTokens.Spacing.xSmall,
            y: DesignTokens.Spacing.xSmall,
            width: DesignTokens.Size.swatch,
            height: DesignTokens.Size.swatch
        )
        colorWell.color = selectedColor
        colorWell.toolTip = customColorToolTip
        colorWell.target = self
        colorWell.action = #selector(customColorChanged(_:))
        if #available(macOS 13.0, *) {
            colorWell.colorWellStyle = .minimal
        }
        addSubview(colorWell)

        let plus = NonHitTestingLabel(labelWithString: "+")
        plus.font = DesignTokens.Typography.labelMediumNS
        plus.textColor = DesignTokens.Colors.labelNS
        plus.alignment = .center
        plus.isEnabled = false
        plus.frame = colorWell.frame
        addSubview(plus, positioned: .above, relativeTo: colorWell)

        updateSelection()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func swatchClicked(_ sender: SwatchButton) {
        selectedColor = sender.swatchColor
        colorWell.color = selectedColor
        onColorChanged?(selectedColor)
    }

    @objc private func customColorChanged(_ sender: NSColorWell) {
        selectedColor = sender.color
        onColorChanged?(selectedColor)
    }

    private func updateSelection() {
        for button in swatchButtons {
            button.showsSelection = button.swatchColor.isEqual(selectedColor)
        }
        customRingLayer.isHidden = colors.contains { $0.isEqual(selectedColor) }
    }

#if DEBUG
    var debugPaletteSelection: [Bool] {
        swatchButtons.map(\.showsSelection)
    }

    var debugCustomSelection: Bool {
        !customRingLayer.isHidden
    }
#endif
}

/// Image card shared by the popover grid and the capture strip.
struct ThumbCard: View {
    let image: NSImage?
    let width: CGFloat
    let height: CGFloat
    let radius: CGFloat
    let isSelected: Bool
    let isLifted: Bool
    let copySucceeded: Bool
    let onPreview: () -> Void
    let onCopy: () -> Void
    let onSelect: (() -> Void)?
    let onRename: (() -> Void)?
    let onCopyText: (() -> Void)?
    let onEditAnnotations: (() -> Void)?
    let isRecognizingText: Bool
    let textCopySucceeded: Bool
    let textCopyFailed: Bool

    @State private var isHovered = false

    init(
        image: NSImage?,
        width: CGFloat,
        height: CGFloat,
        radius: CGFloat,
        isSelected: Bool,
        isLifted: Bool,
        copySucceeded: Bool,
        onPreview: @escaping () -> Void,
        onCopy: @escaping () -> Void,
        onSelect: (() -> Void)?,
        onRename: (() -> Void)?,
        onCopyText: (() -> Void)? = nil,
        onEditAnnotations: (() -> Void)? = nil,
        isRecognizingText: Bool = false,
        textCopySucceeded: Bool = false,
        textCopyFailed: Bool = false
    ) {
        self.image = image
        self.width = width
        self.height = height
        self.radius = radius
        self.isSelected = isSelected
        self.isLifted = isLifted
        self.copySucceeded = copySucceeded
        self.onPreview = onPreview
        self.onCopy = onCopy
        self.onSelect = onSelect
        self.onRename = onRename
        self.onCopyText = onCopyText
        self.onEditAnnotations = onEditAnnotations
        self.isRecognizingText = isRecognizingText
        self.textCopySucceeded = textCopySucceeded
        self.textCopyFailed = textCopyFailed
    }

    var body: some View {
        ZStack {
            DesignTokens.Colors.surface2

            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "photo")
                    .font(DesignTokens.Typography.icon)
                    .foregroundStyle(DesignTokens.Colors.secondaryLabel)
            }

            if showsActions {
                DesignTokens.Colors.scrim

                HStack(spacing: DesignTokens.Spacing.xSmall) {
                    glassAction(
                        symbol: "eye",
                        help: "Preview capture",
                        action: onPreview
                    )
                    glassAction(
                        symbol: copySucceeded ? "checkmark" : "doc.on.doc",
                        help: "Copy capture path",
                        action: onCopy
                    )
                    if let onCopyText {
                        ocrGlassAction(action: onCopyText)
                    }
                    if let onEditAnnotations {
                        glassAction(
                            symbol: "pencil.and.outline",
                            help: "Edit annotations",
                            action: onEditAnnotations
                        )
                    }
                    if let onRename {
                        glassAction(
                            symbol: "pencil",
                            help: "Rename capture",
                            action: onRename
                        )
                    }
                }
                .transition(.opacity)
            }

            if isSelected || (isHovered && onSelect != nil) {
                VStack {
                    HStack {
                        Button(action: { onSelect?() }) {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(DesignTokens.Typography.icon)
                                .foregroundStyle(
                                    isSelected
                                        ? DesignTokens.Colors.accent
                                        : DesignTokens.Colors.label
                                )
                                .frame(
                                    width: DesignTokens.Size.glassButton,
                                    height: DesignTokens.Size.glassButton
                                )
                                .background(DesignTokens.Colors.glassButton)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(onSelect == nil)
                        Spacer()
                    }
                    Spacer()
                }
                .padding(DesignTokens.Spacing.xSmall)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: radius))
        .overlay(
            RoundedRectangle(cornerRadius: radius)
                .stroke(
                    isSelected ? DesignTokens.Colors.accent : DesignTokens.Colors.hairline,
                    lineWidth: isSelected
                        ? DesignTokens.Size.selectionRing
                        : DesignTokens.Size.hairline
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: radius))
        .scaleEffect(
            isLifted
                ? DesignTokens.Motion.dragLiftScale
                : DesignTokens.Motion.restingScale
        )
        .shadow(
            color: isLifted ? DesignTokens.Colors.shadow : DesignTokens.Colors.clear,
            radius: DesignTokens.Elevation.blur,
            x: .zero,
            y: DesignTokens.Elevation.y
        )
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: DesignTokens.Motion.hoverFade), value: showsActions)
    }

    private var showsActions: Bool {
        isHovered || isRecognizingText || textCopySucceeded || textCopyFailed
    }

    private func glassAction(
        symbol: String,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(DesignTokens.Typography.labelMedium)
                .foregroundStyle(DesignTokens.Colors.label)
                .frame(
                    width: DesignTokens.Size.glassButton,
                    height: DesignTokens.Size.glassButton
                )
                .background(DesignTokens.Colors.glassButton)
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(
                        DesignTokens.Colors.hairline,
                        lineWidth: DesignTokens.Size.hairline
                    )
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func ocrGlassAction(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if isRecognizingText {
                    ProgressView()
                        .controlSize(.small)
                        .tint(DesignTokens.Colors.label)
                } else {
                    Image(systemName: ocrSymbol)
                        .font(DesignTokens.Typography.labelMedium)
                        .foregroundStyle(ocrForeground)
                }
            }
            .frame(
                width: DesignTokens.Size.glassButton,
                height: DesignTokens.Size.glassButton
            )
            .background(DesignTokens.Colors.glassButton)
            .clipShape(Circle())
            .overlay(
                Circle().stroke(
                    DesignTokens.Colors.hairline,
                    lineWidth: DesignTokens.Size.hairline
                )
            )
        }
        .buttonStyle(.plain)
        .disabled(isRecognizingText)
        .help(ocrHelp)
    }

    private var ocrSymbol: String {
        if textCopySucceeded {
            return "checkmark"
        }
        if textCopyFailed {
            return "exclamationmark.triangle"
        }
        return "textformat"
    }

    private var ocrForeground: Color {
        if textCopySucceeded {
            return DesignTokens.Colors.accent
        }
        if textCopyFailed {
            return DesignTokens.Colors.warning
        }
        return DesignTokens.Colors.label
    }

    private var ocrHelp: String {
        if isRecognizingText {
            return "Recognizing text"
        }
        if textCopySucceeded {
            return "Text copied"
        }
        if textCopyFailed {
            return "No text found"
        }
        return "Copy text"
    }
}
