import AppKit

private final class NonHitTestingImageView: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}

private final class PreviewActionButton: NSButton {
    var normalBackgroundColor = DesignTokens.Colors.clearNS {
        didSet { updateBackground() }
    }
    var highlightedBackgroundColor = DesignTokens.Colors.surface2HoverNS {
        didSet { updateBackground() }
    }

    override var isHighlighted: Bool {
        didSet { updateBackground() }
    }

    override var isEnabled: Bool {
        didSet { updateBackground() }
    }

    private func updateBackground() {
        alphaValue = isEnabled
            ? DesignTokens.Opacity.full
            : DesignTokens.Opacity.disabled
        layer?.backgroundColor = (
            isHighlighted ? highlightedBackgroundColor : normalBackgroundColor
        ).cgColor
    }
}

/// Preview window shown after native capture for markup, rearrangement, OCR,
/// naming, and save/copy. This redesign only changes presentation.
@MainActor
final class CapturePreviewWindow: NSWindow {
    private let onSave: @MainActor (NSImage, Bool, String?) -> Void
    private let onCancel: @MainActor () -> Void
    private let capturedImage: NSImage

    private var annotationOverlay: AnnotationOverlayView!
    private var spriteLayer: SpriteLayerView!
    private var rearrangeBtn: PreviewActionButton!
    private var rearrangeActive = false
    private var undoBtn: IconButton!
    private var redoBtn: IconButton!
    private var toolButtons: [IconButton] = []
    private var annotationColorPicker: SwatchPicker!
    private var textBackgroundColorPicker: SwatchPicker!
    private var blurSlider: NSSlider?
    private var blurValueLabel: NSTextField?
    private var arrowHeadSlider: NSSlider?
    private var arrowHeadValueLabel: NSTextField?
    private var arrowTailSlider: NSSlider?
    private var arrowTailValueLabel: NSTextField?
    private var settingsPopover: NSPopover?
    private weak var annotationBar: NSView?
    private weak var hintToast: HUDCapsule?
    private var filenameField: NSTextField!
    private var copyTextBtn: NSButton!
    private var ocrPopover: NSPopover?
    private var ocrPopoverDelegate: OCRPopoverCloseHandler?

    private let tools: [AnnotationTool] = [
        .pen, .box, .arrow, .text, .blur, .numberBadge, .badge
    ]

    init(
        image: NSImage,
        initialBaseName: String? = nil,
        onSave: @escaping @MainActor (NSImage, Bool, String?) -> Void,
        onCancel: @escaping @MainActor () -> Void
    ) {
        capturedImage = image
        self.onSave = onSave
        self.onCancel = onCancel

        let screen = Self.screenContainingMouse() ?? NSScreen.main ?? NSScreen.screens[0]
        let maxW = screen.frame.width * DesignTokens.Size.previewScreenFraction
        let maxH = screen.frame.height * DesignTokens.Size.previewScreenFraction
        let imgW = image.size.width
        let imgH = image.size.height
        let bottomBarH = DesignTokens.Size.bottomBarHeight
        let toolbarAreaH = DesignTokens.Size.toolbarAreaHeight
        let scale = min(
            1,
            min(maxW / imgW, (maxH - bottomBarH - toolbarAreaH) / imgH)
        )
        let displayW = imgW * scale
        let displayH = imgH * scale
        let windowW = max(displayW, DesignTokens.Size.minimumPreviewWidth)
        let totalH = displayH + bottomBarH + toolbarAreaH

        let windowRect = Self.centeredWindowRect(
            screenFrame: screen.frame,
            windowSize: NSSize(width: windowW, height: totalH)
        )

        super.init(
            contentRect: windowRect,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )

        title = "ImageGrab Preview"
        level = .floating
        isReleasedWhenClosed = false
        appearance = NSAppearance(named: .darkAqua)
        backgroundColor = DesignTokens.Colors.surface0NS

        let container = NSView(frame: NSRect(
            origin: .zero,
            size: NSSize(width: windowW, height: totalH)
        ))
        container.wantsLayer = true
        container.layer?.backgroundColor = DesignTokens.Colors.surface0NS.cgColor

        let imageX = (windowW - displayW) / 2
        let imageFrame = NSRect(
            x: imageX,
            y: bottomBarH,
            width: displayW,
            height: displayH
        )
        let shadowHost = NSView(frame: imageFrame)
        shadowHost.wantsLayer = true
        shadowHost.layer?.backgroundColor = DesignTokens.Colors.surface0NS.cgColor
        shadowHost.layer?.cornerRadius = min(
            DesignTokens.Radius.card,
            DesignTokens.Radius.pillFor(shadowHost.bounds)
        )
        shadowHost.layer?.shadowColor = DesignTokens.Colors.shadowNS.cgColor
        shadowHost.layer?.shadowOpacity = DesignTokens.Elevation.opacity
        shadowHost.layer?.shadowOffset = CGSize(
            width: .zero,
            height: -DesignTokens.Elevation.y
        )
        shadowHost.layer?.shadowRadius = DesignTokens.Elevation.blur

        let clippedCanvas = NSView(frame: shadowHost.bounds)
        clippedCanvas.wantsLayer = true
        clippedCanvas.layer?.cornerRadius = min(
            DesignTokens.Radius.card,
            DesignTokens.Radius.pillFor(clippedCanvas.bounds)
        )
        clippedCanvas.layer?.masksToBounds = true
        clippedCanvas.layer?.borderColor = DesignTokens.Colors.hairlineNS.cgColor
        clippedCanvas.layer?.borderWidth = DesignTokens.Size.hairline

        let imageView = NSImageView(frame: clippedCanvas.bounds)
        imageView.image = image
        imageView.imageScaling = .scaleProportionallyUpOrDown
        clippedCanvas.addSubview(imageView)

        let sprites = SpriteLayerView(frame: clippedCanvas.bounds)
        sprites.setSource(image)
        sprites.onSpritesChanged = { [weak self] in
            self?.updateUndoRedoButtons()
        }
        spriteLayer = sprites
        clippedCanvas.addSubview(sprites)

        let overlay = AnnotationOverlayView(frame: clippedCanvas.bounds)
        overlay.currentColor = DesignTokens.Colors.defaultAnnotationNS
        overlay.currentTextBackgroundColor =
            DesignTokens.Colors.defaultTextBackgroundNS
        overlay.setSourceImage(image)
        overlay.onAnnotationsChanged = { [weak self] in
            self?.updateUndoRedoButtons()
        }
        overlay.onSelectionChanged = { [weak self] in
            self?.refreshAnnotationControls()
        }
        overlay.onTextEditingChanged = { [weak self] isEditing in
            guard isEditing else { return }
            self?.showHintToast("Voxary ready — hold right ⌥ and speak")
        }
        annotationOverlay = overlay
        clippedCanvas.addSubview(overlay)

        sprites.onSpritesChanged = { [weak self] in
            guard let self else { return }
            self.annotationOverlay.setSourceImage(
                self.spriteLayer.compositeOnto(image: self.capturedImage)
            )
            self.updateUndoRedoButtons()
        }

        shadowHost.addSubview(clippedCanvas)
        container.addSubview(shadowHost)

        let annotBar = NSView(frame: NSRect(
            x: .zero,
            y: bottomBarH + displayH,
            width: windowW,
            height: toolbarAreaH
        ))
        annotBar.wantsLayer = true
        annotBar.layer?.backgroundColor = DesignTokens.Colors.surface0NS.cgColor
        annotationBar = annotBar
        setupAnnotationBar(annotBar)
        container.addSubview(annotBar)

        let bottomBar = NSView(frame: NSRect(
            x: .zero,
            y: .zero,
            width: windowW,
            height: bottomBarH
        ))
        bottomBar.wantsLayer = true
        bottomBar.layer?.backgroundColor = DesignTokens.Colors.surface1NS.cgColor
        setupBottomBar(bottomBar, width: windowW, imgW: imgW, imgH: imgH)
        container.addSubview(bottomBar)

        contentView = container
        initialFirstResponder = overlay
        filenameField.stringValue = initialBaseName ?? defaultCaptureBaseName()
        writeDebugHierarchyDumpIfRequested()
    }

    static func centeredWindowRect(screenFrame: NSRect, windowSize: NSSize) -> NSRect {
        NSRect(
            x: screenFrame.midX - (windowSize.width / 2),
            y: screenFrame.midY - (windowSize.height / 2),
            width: windowSize.width,
            height: windowSize.height
        )
    }

    private static func screenContainingMouse() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
    }

    private func writeDebugHierarchyDumpIfRequested() {
        guard ProcessInfo.processInfo.environment["IMAGEGRAB_DEBUG_DUMP"] == "1",
              let contentView else { return }

        var lines: [String] = []
        func append(_ view: NSView, depth: Int) {
            let indent = String(repeating: "  ", count: depth)
            lines.append(
                "\(indent)\(String(describing: type(of: view))) " +
                "frame=\(view.frame) " +
                "isHidden=\(view.isHidden) " +
                "alphaValue=\(view.alphaValue) " +
                "wantsLayer=\(view.wantsLayer) " +
                "hasLayerBackground=\(view.layer?.backgroundColor != nil)"
            )
            view.subviews.forEach { append($0, depth: depth + 1) }
        }

        append(contentView, depth: 0)
        try? lines.joined(separator: "\n").write(
            toFile: "/tmp/imagegrab-dump.txt",
            atomically: true,
            encoding: .utf8
        )
    }

    // MARK: - Annotation toolbar

    private func setupAnnotationBar(_ bar: NSView) {
        var capsuleSubviews: [NSView] = []
        var x = DesignTokens.Size.capsulePadding
        let y = DesignTokens.Size.capsulePadding

        let toolDefinitions = [
            ("pencil.tip", "Pen", "Draw freehand"),
            ("rectangle.dashed", "Box", "Draw a box"),
            ("arrow.up.right", "Arrow", "Draw an arrow; click again for head and tail settings"),
            (
                "textformat",
                "Text",
                "Add editable text; hold right Option to dictate with Voxary"
            ),
            ("circle.hexagongrid.fill", "Blur", "Draw pixel blur; click again for strength"),
            ("number.circle.fill", "Numbered badge", "Drop numbered step badges"),
            ("hand.raised.slash", "NOPE! stamp", "Add a movable NOPE! badge")
        ]

        for (index, definition) in toolDefinitions.enumerated() {
            let button = IconButton(
                symbolName: definition.0,
                accessibilityLabel: definition.1,
                target: self,
                action: #selector(toolChanged(_:))
            )
            button.tag = index
            button.toolTip = definition.2
            button.frame = NSRect(
                x: x,
                y: y,
                width: DesignTokens.Size.iconButton,
                height: DesignTokens.Size.iconButton
            )
            button.isSelectedState = index == DesignTokens.Behavior.defaultToolIndex
            capsuleSubviews.append(button)
            toolButtons.append(button)
            x += DesignTokens.Size.iconButton + DesignTokens.Size.toolbarGap
        }

        x += DesignTokens.Spacing.xSmall
        capsuleSubviews.append(separatorView(at: x, y: y))
        x += DesignTokens.Spacing.small

        let annotationPickerGlyph = pickerGlyph(
            symbolName: "textformat",
            accessibilityLabel: "Text colour"
        )
        annotationPickerGlyph.identifier =
            NSUserInterfaceItemIdentifier("annotationTextColorGlyph")
        annotationPickerGlyph.frame = NSRect(
            x: x,
            y: y + ((DesignTokens.Size.iconButton - DesignTokens.Size.pickerGlyph) / 2),
            width: DesignTokens.Size.pickerGlyph,
            height: DesignTokens.Size.pickerGlyph
        )
        capsuleSubviews.append(annotationPickerGlyph)
        x += DesignTokens.Size.pickerGlyph + DesignTokens.Size.pickerGlyphGap

        let annotationPicker = SwatchPicker(
            selectedColor: annotationOverlay.currentColor,
            swatchToolTipPrefix: "Text and annotation colour",
            customColorToolTip: "Choose a custom annotation colour"
        )
        annotationPicker.identifier =
            NSUserInterfaceItemIdentifier("annotationTextColorPicker")
        annotationPicker.setAccessibilityLabel("Text and annotation colour")
        annotationPicker.frame = NSRect(
            x: x,
            y: y,
            width: annotationPicker.frame.width,
            height: annotationPicker.frame.height
        )
        annotationPicker.onColorChanged = { [weak self] color in
            self?.annotationOverlay.currentColor = color
        }
        annotationColorPicker = annotationPicker
        capsuleSubviews.append(annotationPicker)
        x += annotationPicker.frame.width + DesignTokens.Spacing.small

        capsuleSubviews.append(separatorView(at: x, y: y))
        x += DesignTokens.Spacing.small

        let textBackgroundPickerGlyph = pickerGlyph(
            symbolName: "a.square.fill",
            accessibilityLabel: "Text background colour"
        )
        textBackgroundPickerGlyph.identifier =
            NSUserInterfaceItemIdentifier("textBackgroundColorGlyph")
        textBackgroundPickerGlyph.frame = NSRect(
            x: x,
            y: y + ((DesignTokens.Size.iconButton - DesignTokens.Size.pickerGlyph) / 2),
            width: DesignTokens.Size.pickerGlyph,
            height: DesignTokens.Size.pickerGlyph
        )
        capsuleSubviews.append(textBackgroundPickerGlyph)
        x += DesignTokens.Size.pickerGlyph + DesignTokens.Size.pickerGlyphGap

        let textPicker = SwatchPicker(
            selectedColor: annotationOverlay.currentTextBackgroundColor,
            swatchToolTipPrefix: "Text background colour",
            customColorToolTip: "Choose a custom text background colour"
        )
        textPicker.identifier =
            NSUserInterfaceItemIdentifier("textBackgroundColorPicker")
        textPicker.setAccessibilityLabel("Text background colour")
        textPicker.toolTip = "Text background colour"
        textPicker.frame = NSRect(
            x: x,
            y: y,
            width: textPicker.frame.width,
            height: textPicker.frame.height
        )
        textPicker.onColorChanged = { [weak self] color in
            self?.annotationOverlay.currentTextBackgroundColor = color
        }
        textBackgroundColorPicker = textPicker
        capsuleSubviews.append(textPicker)
        x += textPicker.frame.width + DesignTokens.Spacing.small

        capsuleSubviews.append(separatorView(at: x, y: y))
        x += DesignTokens.Spacing.small

        let undo = IconButton(
            symbolName: "arrow.uturn.backward",
            accessibilityLabel: "Undo",
            target: self,
            action: #selector(undoClicked)
        )
        undo.toolTip = "Undo (Cmd+Z)"
        undo.isEnabled = false
        undo.frame = NSRect(
            x: x,
            y: y,
            width: DesignTokens.Size.iconButton,
            height: DesignTokens.Size.iconButton
        )
        undoBtn = undo
        capsuleSubviews.append(undo)
        x += DesignTokens.Size.iconButton + DesignTokens.Size.toolbarGap

        let redo = IconButton(
            symbolName: "arrow.uturn.forward",
            accessibilityLabel: "Redo",
            target: self,
            action: #selector(redoClicked)
        )
        redo.toolTip = "Redo (Cmd+Shift+Z)"
        redo.isEnabled = false
        redo.frame = NSRect(
            x: x,
            y: y,
            width: DesignTokens.Size.iconButton,
            height: DesignTokens.Size.iconButton
        )
        redoBtn = redo
        capsuleSubviews.append(redo)
        x += DesignTokens.Size.iconButton + DesignTokens.Size.capsulePadding

        let capsule = HUDCapsule(frame: NSRect(
            x: (bar.bounds.width - x) / 2,
            y: DesignTokens.Spacing.small,
            width: x,
            height: DesignTokens.Size.toolbarHeight
        ))
        capsuleSubviews.forEach(capsule.addSubview)
        bar.addSubview(capsule)
        refreshAnnotationControls(showHint: false)
    }

    private func pickerGlyph(
        symbolName: String,
        accessibilityLabel: String
    ) -> NSImageView {
        let glyph = NonHitTestingImageView()
        glyph.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: accessibilityLabel
        )?.withSymbolConfiguration(NSImage.SymbolConfiguration(
            pointSize: DesignTokens.Size.pickerGlyphPoint,
            weight: .regular
        ))
        glyph.contentTintColor = DesignTokens.Colors.secondaryLabelNS
        glyph.imageScaling = .scaleProportionallyDown
        glyph.setAccessibilityElement(false)
        return glyph
    }

    private func separatorView(at x: CGFloat, y: CGFloat) -> NSView {
        let separator = NSView(frame: NSRect(
            x: x,
            y: y + DesignTokens.Size.toolbarDividerInset,
            width: DesignTokens.Size.dividerWidth,
            height: DesignTokens.Size.dividerLength
        ))
        separator.wantsLayer = true
        separator.layer?.backgroundColor = DesignTokens.Colors.hairlineNS.cgColor
        return separator
    }

    private func showSettingsPopover(for button: IconButton, tool: AnnotationTool) {
        settingsPopover?.performClose(nil)

        let controller = NSViewController()
        let content = NSView(frame: NSRect(
            origin: .zero,
            size: NSSize(
                width: DesignTokens.Size.settingsPopoverWidth,
                height: DesignTokens.Size.settingsPopoverHeight
            )
        ))
        content.wantsLayer = true
        content.layer?.backgroundColor = DesignTokens.Colors.surface1NS.cgColor
        content.appearance = NSAppearance(named: .darkAqua)

        if tool == .blur {
            setupBlurControls(in: content)
        } else {
            setupArrowControls(in: content)
        }

        controller.view = content
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = content.frame.size
        popover.contentViewController = controller
        settingsPopover = popover
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .maxY)
        refreshAnnotationControls(showHint: false)
    }

    private func setupBlurControls(in content: NSView) {
        let label = settingsLabel("Blur")
        label.frame = NSRect(
            x: DesignTokens.Spacing.medium,
            y: DesignTokens.Size.settingsLabelY,
            width: DesignTokens.Size.settingsLabelWidth,
            height: DesignTokens.Size.settingsLabelHeight
        )
        content.addSubview(label)

        let slider = NSSlider(
            value: Double(annotationOverlay.currentBlurRadius),
            minValue: DesignTokens.Behavior.blurMinimum,
            maxValue: DesignTokens.Behavior.blurMaximum,
            target: self,
            action: #selector(blurRadiusChanged(_:))
        )
        slider.frame = NSRect(
            x: DesignTokens.Size.settingsSliderX,
            y: DesignTokens.Size.settingsControlY,
            width: DesignTokens.Size.settingsWideSliderWidth,
            height: DesignTokens.Size.settingsControlHeight
        )
        slider.toolTip = "Pixel blur strength"
        blurSlider = slider
        content.addSubview(slider)

        let value = settingsValueLabel()
        value.frame = NSRect(
            x: DesignTokens.Size.settingsWideValueX,
            y: DesignTokens.Size.settingsLabelY,
            width: DesignTokens.Size.settingsValueWidth,
            height: DesignTokens.Size.settingsLabelHeight
        )
        blurValueLabel = value
        content.addSubview(value)
    }

    private func setupArrowControls(in content: NSView) {
        let headLabel = settingsLabel("Head")
        headLabel.frame = NSRect(
            x: DesignTokens.Spacing.medium,
            y: DesignTokens.Size.settingsUpperLabelY,
            width: DesignTokens.Size.settingsLabelWidth,
            height: DesignTokens.Size.settingsCompactLabelHeight
        )
        content.addSubview(headLabel)

        let headSlider = NSSlider(
            value: Double(annotationOverlay.currentArrowHeadSize),
            minValue: DesignTokens.Behavior.arrowHeadMinimum,
            maxValue: DesignTokens.Behavior.arrowHeadMaximum,
            target: self,
            action: #selector(arrowHeadSizeChanged(_:))
        )
        headSlider.frame = NSRect(
            x: DesignTokens.Size.settingsSliderX,
            y: DesignTokens.Size.settingsUpperControlY,
            width: DesignTokens.Size.settingsCompactSliderWidth,
            height: DesignTokens.Size.settingsCompactControlHeight
        )
        headSlider.toolTip = "Arrow head size"
        arrowHeadSlider = headSlider
        content.addSubview(headSlider)

        let headValue = settingsValueLabel()
        headValue.frame = NSRect(
            x: DesignTokens.Size.settingsCompactValueX,
            y: DesignTokens.Size.settingsUpperLabelY,
            width: DesignTokens.Size.settingsValueWidth,
            height: DesignTokens.Size.settingsCompactLabelHeight
        )
        arrowHeadValueLabel = headValue
        content.addSubview(headValue)

        let tailLabel = settingsLabel("Tail")
        tailLabel.frame = NSRect(
            x: DesignTokens.Size.settingsSecondColumnX,
            y: DesignTokens.Size.settingsUpperLabelY,
            width: DesignTokens.Size.settingsLabelWidth,
            height: DesignTokens.Size.settingsCompactLabelHeight
        )
        content.addSubview(tailLabel)

        let tailSlider = NSSlider(
            value: Double(annotationOverlay.currentArrowTailWidth),
            minValue: DesignTokens.Behavior.arrowTailMinimum,
            maxValue: DesignTokens.Behavior.arrowTailMaximum,
            target: self,
            action: #selector(arrowTailWidthChanged(_:))
        )
        tailSlider.frame = NSRect(
            x: DesignTokens.Size.settingsSecondSliderX,
            y: DesignTokens.Size.settingsUpperControlY,
            width: DesignTokens.Size.settingsCompactSliderWidth,
            height: DesignTokens.Size.settingsCompactControlHeight
        )
        tailSlider.toolTip = "Arrow tail thickness"
        arrowTailSlider = tailSlider
        content.addSubview(tailSlider)

        let tailValue = settingsValueLabel()
        tailValue.frame = NSRect(
            x: DesignTokens.Size.settingsSecondValueX,
            y: DesignTokens.Size.settingsUpperLabelY,
            width: DesignTokens.Size.settingsValueWidth,
            height: DesignTokens.Size.settingsCompactLabelHeight
        )
        arrowTailValueLabel = tailValue
        content.addSubview(tailValue)
    }

    private func settingsLabel(_ title: String) -> NSTextField {
        let label = NSTextField(labelWithString: title)
        label.font = DesignTokens.Typography.labelNS
        label.textColor = DesignTokens.Colors.secondaryLabelNS
        return label
    }

    private func settingsValueLabel() -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.font = DesignTokens.Typography.monoNS
        label.textColor = DesignTokens.Colors.secondaryLabelNS
        label.alignment = .right
        return label
    }

    private func showHintToast(_ text: String) {
        guard !text.isEmpty, let bar = annotationBar else { return }
        hintToast?.removeFromSuperview()

        let label = NSTextField(labelWithString: text)
        label.font = DesignTokens.Typography.labelNS
        label.textColor = DesignTokens.Colors.secondaryLabelNS
        label.alignment = .center
        label.frame = NSRect(
            origin: .zero,
            size: NSSize(
                width: DesignTokens.Size.toastWidth,
                height: DesignTokens.Size.toastHeight
            )
        )

        let toast = HUDCapsule(frame: NSRect(
            x: (bar.bounds.width - DesignTokens.Size.toastWidth) / 2,
            y: DesignTokens.Size.toastY,
            width: DesignTokens.Size.toastWidth,
            height: DesignTokens.Size.toastHeight
        ))
        toast.alphaValue = DesignTokens.Opacity.full
        toast.addSubview(label)
        bar.addSubview(toast)
        hintToast = toast

        DispatchQueue.main.asyncAfter(
            deadline: .now() + DesignTokens.Motion.toastHold
        ) { [weak self, weak toast] in
            guard let self, let toast, self.hintToast === toast else { return }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = DesignTokens.Motion.toastFade
                toast.animator().alphaValue = .zero
            } completionHandler: { [weak self, weak toast] in
                Task { @MainActor in
                    toast?.removeFromSuperview()
                    if self?.hintToast === toast {
                        self?.hintToast = nil
                    }
                }
            }
        }
    }

    // MARK: - Bottom action bar

    private func setupBottomBar(
        _ bar: NSView,
        width: CGFloat,
        imgW: CGFloat,
        imgH: CGFloat
    ) {
        let topHairline = NSView(frame: NSRect(
            x: .zero,
            y: bar.bounds.height - DesignTokens.Size.hairline,
            width: bar.bounds.width,
            height: DesignTokens.Size.hairline
        ))
        topHairline.wantsLayer = true
        topHairline.layer?.backgroundColor = DesignTokens.Colors.hairlineNS.cgColor
        bar.addSubview(topHairline)

        let actionY = (bar.bounds.height - DesignTokens.Size.iconButton) / 2
        let gap = DesignTokens.Spacing.small
        var actionX = width - DesignTokens.Spacing.xLarge

        let saveCopyX = actionX - DesignTokens.Size.primaryActionWidth
        let saveCopy = styledPreviewButton(
            title: "Save & Copy",
            frame: NSRect(
                x: saveCopyX,
                y: actionY,
                width: DesignTokens.Size.primaryActionWidth,
                height: DesignTokens.Size.iconButton
            ),
            backgroundColor: DesignTokens.Colors.accentNS,
            highlightedColor: DesignTokens.Colors.accentPressedNS,
            textColor: .white,
            action: #selector(saveAndCopyImageClicked)
        )
        saveCopy.keyEquivalent = "\r"
        bar.addSubview(saveCopy)
        actionX = saveCopyX - gap

        let saveX = actionX - DesignTokens.Size.minimumActionWidth
        let save = styledPreviewButton(
            title: "Save",
            frame: NSRect(
                x: saveX,
                y: actionY,
                width: DesignTokens.Size.minimumActionWidth,
                height: DesignTokens.Size.iconButton
            ),
            backgroundColor: DesignTokens.Colors.clearNS,
            highlightedColor: DesignTokens.Colors.surface2NS,
            textColor: DesignTokens.Colors.labelNS,
            action: #selector(saveClicked),
            borderColor: DesignTokens.Colors.hairlineNS
        )
        bar.addSubview(save)
        actionX = saveX - gap

        let cancelX = actionX - DesignTokens.Size.minimumActionWidth
        let cancel = styledPreviewButton(
            title: "Cancel",
            frame: NSRect(
                x: cancelX,
                y: actionY,
                width: DesignTokens.Size.minimumActionWidth,
                height: DesignTokens.Size.iconButton
            ),
            backgroundColor: DesignTokens.Colors.clearNS,
            highlightedColor: DesignTokens.Colors.surface2NS,
            textColor: DesignTokens.Colors.secondaryLabelNS,
            action: #selector(cancelClicked)
        )
        bar.addSubview(cancel)
        actionX = cancelX - gap

        let copyTextX = actionX - DesignTokens.Size.previewUtilityWidth
        let copyText = styledPreviewButton(
            title: "Copy Text",
            frame: NSRect(
                x: copyTextX,
                y: actionY,
                width: DesignTokens.Size.previewUtilityWidth,
                height: DesignTokens.Size.iconButton
            ),
            backgroundColor: DesignTokens.Colors.surface2NS,
            highlightedColor: DesignTokens.Colors.surface2HoverNS,
            textColor: DesignTokens.Colors.labelNS,
            action: #selector(copyTextClicked)
        )
        copyText.toolTip = "Copy recognized text from this capture"
        copyTextBtn = copyText
        bar.addSubview(copyText)
        actionX = copyTextX - gap

        let rearrangeX = actionX - DesignTokens.Size.previewUtilityWidth
        let rearrange = styledPreviewButton(
            title: "Rearrange",
            frame: NSRect(
                x: rearrangeX,
                y: actionY,
                width: DesignTokens.Size.previewUtilityWidth,
                height: DesignTokens.Size.iconButton
            ),
            backgroundColor: DesignTokens.Colors.surface2NS,
            highlightedColor: DesignTokens.Colors.surface2HoverNS,
            textColor: DesignTokens.Colors.labelNS,
            action: #selector(toggleRearrange)
        )
        rearrange.toolTip = "Lift parts of the screenshot and drag them to mock up changes"
        rearrangeBtn = rearrange
        bar.addSubview(rearrange)

        let metadata = NSTextField(
            labelWithString: "\(Int(imgW)) × \(Int(imgH)) px · PNG"
        )
        metadata.font = DesignTokens.Typography.monoNS
        metadata.textColor = DesignTokens.Colors.secondaryLabelNS
        metadata.frame = NSRect(
            x: DesignTokens.Spacing.xLarge,
            y: actionY + DesignTokens.Size.metadataBaselineInset,
            width: DesignTokens.Size.metadataWidth,
            height: DesignTokens.Size.iconButton
        )
        bar.addSubview(metadata)

        let nameFieldX = DesignTokens.Spacing.xLarge
            + DesignTokens.Size.metadataWidth
            + DesignTokens.Spacing.small
        let nameFieldW = max(
            rearrangeX - gap - nameFieldX,
            DesignTokens.Size.filenameMinimumWidth
        )
        let nameField = NSTextField(frame: NSRect(
            x: nameFieldX,
            y: actionY,
            width: nameFieldW,
            height: DesignTokens.Size.filenameHeight
        ))
        nameField.font = DesignTokens.Typography.bodyNS
        nameField.textColor = DesignTokens.Colors.labelNS
        nameField.placeholderString = "Name this capture"
        nameField.bezelStyle = .roundedBezel
        nameField.lineBreakMode = .byTruncatingMiddle
        nameField.toolTip = "Rename capture before saving"
        filenameField = nameField
        bar.addSubview(nameField)
    }

    private func styledPreviewButton(
        title: String,
        frame: NSRect,
        backgroundColor: NSColor,
        highlightedColor: NSColor,
        textColor: NSColor,
        action: Selector,
        borderColor: NSColor? = nil
    ) -> PreviewActionButton {
        let button = PreviewActionButton(title: title, target: self, action: action)
        button.frame = frame
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = DesignTokens.Radius.card
        button.normalBackgroundColor = backgroundColor
        button.highlightedBackgroundColor = highlightedColor
        button.layer?.backgroundColor = backgroundColor.cgColor
        if let borderColor {
            button.layer?.borderColor = borderColor.cgColor
            button.layer?.borderWidth = DesignTokens.Size.hairline
        }
        setPreviewButtonTitle(button, title, textColor: textColor)
        return button
    }

    private func setPreviewButtonTitle(
        _ button: NSButton,
        _ title: String,
        textColor: NSColor
    ) {
        let attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .foregroundColor: textColor,
                .font: DesignTokens.Typography.bodyNS
            ]
        )
        button.title = title
        button.attributedTitle = attributedTitle
        button.attributedAlternateTitle = attributedTitle
    }

    // MARK: - Window and keys

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    func show() {
        makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    override func keyDown(with event: NSEvent) {
        if isFilenameFieldEditing {
            super.keyDown(with: event)
            return
        }
        if rearrangeActive {
            if spriteLayer.handleKeyDown(event) {
                return
            }
        } else if annotationOverlay.handleKeyDown(event) {
            return
        }
        if event.modifierFlags.contains(.command),
           event.modifierFlags.contains(.shift),
           event.charactersIgnoringModifiers == "z" {
            redoClicked()
            return
        }
        if event.modifierFlags.contains(.command),
           event.charactersIgnoringModifiers == "z" {
            undoClicked()
            return
        }
        if event.keyCode == DesignTokens.Behavior.escapeKeyCode {
            cancelClicked()
            return
        }
        super.keyDown(with: event)
    }

    private var isFilenameFieldEditing: Bool {
        guard let editor = filenameField.currentEditor() else { return false }
        return firstResponder === editor
    }

    // MARK: - Actions

    @objc private func toolChanged(_ sender: IconButton) {
        annotationOverlay.commitTextIfNeeded()
        annotationOverlay.deselectAnnotation()
        let tool = tools[sender.tag]
        annotationOverlay.currentTool = tool
        refreshAnnotationControls()

        if tool == .arrow || tool == .blur {
            showSettingsPopover(for: sender, tool: tool)
        }
    }

    @objc private func blurRadiusChanged(_ sender: NSSlider) {
        let radius = CGFloat(sender.doubleValue.rounded())
        annotationOverlay.currentBlurRadius = radius
        blurValueLabel?.stringValue = "\(Int(radius)) px"
    }

    @objc private func arrowHeadSizeChanged(_ sender: NSSlider) {
        let size = CGFloat(sender.doubleValue.rounded())
        annotationOverlay.currentArrowHeadSize = size
        arrowHeadValueLabel?.stringValue = "\(Int(size)) px"
    }

    @objc private func arrowTailWidthChanged(_ sender: NSSlider) {
        let width = CGFloat(
            (sender.doubleValue * DesignTokens.Behavior.arrowTailStepDenominator)
                .rounded()
                / DesignTokens.Behavior.arrowTailStepDenominator
        )
        annotationOverlay.currentArrowTailWidth = width
        arrowTailValueLabel?.stringValue = String(format: "%.1f px", width)
    }

    @objc private func toggleRearrange() {
        annotationOverlay.commitTextIfNeeded()
        rearrangeActive.toggle()
        spriteLayer.isActive = rearrangeActive
        annotationOverlay.interactionEnabled = !rearrangeActive

        rearrangeBtn.normalBackgroundColor = rearrangeActive
            ? DesignTokens.Colors.accentNS
            : DesignTokens.Colors.surface2NS
        rearrangeBtn.highlightedBackgroundColor = rearrangeActive
            ? DesignTokens.Colors.accentPressedNS
            : DesignTokens.Colors.surface2HoverNS
        setPreviewButtonTitle(
            rearrangeBtn,
            "Rearrange",
            textColor: rearrangeActive ? .white : DesignTokens.Colors.labelNS
        )

        makeFirstResponder(rearrangeActive ? spriteLayer : annotationOverlay)
        updateUndoRedoButtons()
        showHintToast(
            rearrangeActive
                ? "Select a region to lift and move"
                : "Annotation tools restored"
        )
    }

    @objc private func undoClicked() {
        if rearrangeActive {
            spriteLayer.undo()
        } else {
            annotationOverlay.undo()
        }
    }

    @objc private func redoClicked() {
        if rearrangeActive {
            spriteLayer.redo()
        } else {
            annotationOverlay.redo()
        }
    }

    private func updateUndoRedoButtons() {
        undoBtn.isEnabled = rearrangeActive
            ? spriteLayer.canUndo
            : annotationOverlay.canUndo
        redoBtn.isEnabled = rearrangeActive
            ? spriteLayer.canRedo
            : annotationOverlay.canRedo
    }

    private func refreshAnnotationControls(showHint: Bool = true) {
        guard annotationOverlay != nil else { return }
        let effectiveTool = annotationOverlay.selectedAnnotationTool
            ?? annotationOverlay.currentTool

        for (index, button) in toolButtons.enumerated() {
            button.isSelectedState = tools[index] == effectiveTool
        }
        annotationColorPicker?.selectedColor = annotationOverlay.currentColor
        textBackgroundColorPicker?.selectedColor =
            annotationOverlay.currentTextBackgroundColor

        blurSlider?.doubleValue = Double(annotationOverlay.currentBlurRadius)
        blurValueLabel?.stringValue =
            "\(Int(annotationOverlay.currentBlurRadius.rounded())) px"
        arrowHeadSlider?.doubleValue = Double(annotationOverlay.currentArrowHeadSize)
        arrowHeadValueLabel?.stringValue =
            "\(Int(annotationOverlay.currentArrowHeadSize.rounded())) px"
        arrowTailSlider?.doubleValue = Double(annotationOverlay.currentArrowTailWidth)
        arrowTailValueLabel?.stringValue = String(
            format: "%.1f px",
            annotationOverlay.currentArrowTailWidth
        )

        guard showHint else { return }
        switch effectiveTool {
        case .text:
            showHintToast("Click image, then use right ⌥ for Voxary")
        case .badge:
            showHintToast("Click to place NOPE! badge")
        case .numberBadge:
            showHintToast("Click to drop 1, 2, 3…")
        case .pen, .box:
            showHintToast("Select item to edit colour")
        case .arrow:
            showHintToast("Arrow settings opened")
        case .blur:
            showHintToast("Blur strength opened")
        }
    }

    @objc private func copyTextClicked() {
        if let existing = ocrPopover, existing.isShown {
            existing.performClose(nil)
            return
        }

        let presenter = OCRResultPresenter(image: capturedImage)
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        let controller = OCRResultViewController(
            presenter: presenter,
            onCopy: { [weak self] in
                self?.ocrPopover?.performClose(nil)
            },
            onDismiss: { [weak self] in
                self?.ocrPopover?.performClose(nil)
            }
        )
        popover.contentViewController = controller

        let delegate = OCRPopoverCloseHandler { [weak self] in
            guard let self else { return }
            self.ocrPopover = nil
            self.ocrPopoverDelegate = nil
        }
        popover.delegate = delegate
        ocrPopoverDelegate = delegate
        ocrPopover = popover
        popover.show(
            relativeTo: copyTextBtn.bounds,
            of: copyTextBtn,
            preferredEdge: .maxY
        )
    }

    private func finalImage() -> NSImage {
        annotationOverlay.commitTextIfNeeded()
        let plate = spriteLayer.compositeOnto(image: capturedImage)
        return annotationOverlay.compositeOnto(image: plate)
    }

    private func requestedBaseName() -> String? {
        filenameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func defaultCaptureBaseName() -> String {
        "capture-\(Self.timestampFormatter.string(from: Date()))"
    }

    @objc private func saveClicked() {
        orderOut(nil)
        onSave(finalImage(), false, requestedBaseName())
    }

    @objc private func saveAndCopyImageClicked() {
        orderOut(nil)
        onSave(finalImage(), true, requestedBaseName())
    }

    @objc private func cancelClicked() {
        orderOut(nil)
        onCancel()
    }

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter
    }()
}
