import AppKit
import XCTest
@testable import ImageGrabKit

@MainActor
final class CapturePreviewWindowTests: XCTestCase {
    func testAnnotationCapsuleAndControlsHaveUsableFrames() {
        let image = NSImage(size: NSSize(width: 64, height: 48))
        let window = CapturePreviewWindow(
            image: image,
            onSave: { _, _, _ in },
            onCancel: {}
        )

        guard let capsule = window.contentView?
            .descendants
            .compactMap({ $0 as? HUDCapsule })
            .first(where: { $0.subviews.contains(where: { $0 is IconButton }) }) else {
            return XCTFail("Expected an annotation HUD capsule")
        }
        guard let bar = capsule.superview else {
            return XCTFail("Expected the annotation capsule to be attached to a bar")
        }

        XCTAssertFalse(bar.subviews.isEmpty)
        XCTAssertFalse(capsule.frame.isEmpty)
        XCTAssertTrue(bar.bounds.contains(capsule.frame))
        XCTAssertFalse(capsule.subviews.isEmpty)

        for subview in capsule.subviews {
            XCTAssertFalse(
                subview.frame.isEmpty,
                "\(type(of: subview)) should have a non-empty frame"
            )
        }
    }

    func testTextColourPickersHaveIndependentWiringAndSelectionRings() throws {
        let image = NSImage(size: NSSize(width: 64, height: 48))
        let window = CapturePreviewWindow(
            image: image,
            onSave: { _, _, _ in },
            onCancel: {}
        )
        let descendants = try XCTUnwrap(window.contentView?.descendants)
        let overlay = try XCTUnwrap(
            descendants.compactMap { $0 as? AnnotationOverlayView }.first
        )
        let textPicker = try XCTUnwrap(
            descendants
                .compactMap { $0 as? SwatchPicker }
                .first {
                    $0.identifier?.rawValue == "annotationTextColorPicker"
                }
        )
        let backgroundPicker = try XCTUnwrap(
            descendants
                .compactMap { $0 as? SwatchPicker }
                .first {
                    $0.identifier?.rawValue == "textBackgroundColorPicker"
                }
        )
        let textGlyph = try XCTUnwrap(
            descendants.first {
                $0.identifier?.rawValue == "annotationTextColorGlyph"
            }
        )
        let backgroundGlyph = try XCTUnwrap(
            descendants.first {
                $0.identifier?.rawValue == "textBackgroundColorGlyph"
            }
        )

        XCTAssertEqual(
            textGlyph.frame.size,
            NSSize(
                width: DesignTokens.Size.pickerGlyph,
                height: DesignTokens.Size.pickerGlyph
            )
        )
        XCTAssertEqual(backgroundGlyph.frame.size, textGlyph.frame.size)
        XCTAssertLessThan(textGlyph.frame.maxX, textPicker.frame.minX)
        XCTAssertLessThan(backgroundGlyph.frame.maxX, backgroundPicker.frame.minX)

        XCTAssertTrue(
            overlay.currentColor.isEqual(DesignTokens.Colors.defaultAnnotationNS)
        )
        XCTAssertTrue(
            overlay.currentTextBackgroundColor.isEqual(
                DesignTokens.Colors.defaultTextBackgroundNS
            )
        )
        XCTAssertFalse(
            overlay.currentColor.isEqual(overlay.currentTextBackgroundColor)
        )

        let textSwatches = textPicker.subviews.compactMap { $0 as? NSButton }
        let backgroundSwatches =
            backgroundPicker.subviews.compactMap { $0 as? NSButton }
        XCTAssertEqual(textSwatches.count, DesignTokens.Colors.annotationPaletteNS.count)
        XCTAssertEqual(
            backgroundSwatches.count,
            DesignTokens.Colors.annotationPaletteNS.count
        )

        // Palette index 5 is black. Only the text/annotation property and ring move.
        textSwatches[5].performClick(nil)
        XCTAssertTrue(overlay.currentColor.isEqual(NSColor.black))
        XCTAssertTrue(
            overlay.currentTextBackgroundColor.isEqual(NSColor.white)
        )
        XCTAssertTrue(textPicker.selectedColor.isEqual(NSColor.black))
        XCTAssertTrue(backgroundPicker.selectedColor.isEqual(NSColor.white))
        XCTAssertEqual(textPicker.debugPaletteSelection, [false, false, false, false, false, true])
        XCTAssertEqual(backgroundPicker.debugPaletteSelection, [false, false, false, false, true, false])

        // Palette index 3 is blue. Only the background property and ring move.
        backgroundSwatches[3].performClick(nil)
        XCTAssertTrue(overlay.currentColor.isEqual(NSColor.black))
        XCTAssertTrue(
            overlay.currentTextBackgroundColor.isEqual(
                DesignTokens.Colors.annotationPaletteNS[3]
            )
        )
        XCTAssertEqual(textPicker.debugPaletteSelection, [false, false, false, false, false, true])
        XCTAssertEqual(backgroundPicker.debugPaletteSelection, [false, false, false, true, false, false])

        // The independently selected values are what the rendered text model commits.
        overlay.currentTool = .text
        overlay.handlePointerDown(at: CGPoint(x: 12, y: 20))
        overlay.debugEditingText = "Independent"
        overlay.debugCommitEditing()
        let annotation = try XCTUnwrap(overlay.debugAnnotations.last)
        XCTAssertTrue(annotation.color.isEqual(NSColor.black))
        XCTAssertTrue(
            annotation.textBackgroundColor.isEqual(
                DesignTokens.Colors.annotationPaletteNS[3]
            )
        )
    }
}

private extension NSView {
    var descendants: [NSView] {
        subviews + subviews.flatMap(\.descendants)
    }
}
