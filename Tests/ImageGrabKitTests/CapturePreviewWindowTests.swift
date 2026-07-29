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
}

private extension NSView {
    var descendants: [NSView] {
        subviews + subviews.flatMap(\.descendants)
    }
}
