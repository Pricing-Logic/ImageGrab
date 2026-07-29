import AppKit
import XCTest
@testable import ImageGrabKit

/// Offscreen render probe: draws the real preview-window hierarchy into a
/// bitmap (no screen, no permissions) and writes it to /tmp for inspection.
@MainActor
final class CapturePreviewRenderProbeTests: XCTestCase {
    func testOffscreenRenderOfAnnotationBar() throws {
        let image = NSImage(size: NSSize(width: 640, height: 480))
        image.lockFocus()
        NSColor.systemTeal.setFill()
        NSRect(x: 0, y: 0, width: 640, height: 480).fill()
        image.unlockFocus()

        let window = CapturePreviewWindow(
            image: image,
            onSave: { _, _, _ in },
            onCancel: {}
        )
        guard let content = window.contentView else {
            return XCTFail("no contentView")
        }
        content.layoutSubtreeIfNeeded()

        guard let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) else {
            return XCTFail("no bitmap rep")
        }
        content.cacheDisplay(in: content.bounds, to: rep)
        let png = rep.representation(using: .png, properties: [:])
        try png?.write(to: URL(fileURLWithPath: "/tmp/imagegrab-render-probe.png"))

        // Sample the annotation bar band (top of window): count distinct colours.
        func findCapsule(_ v: NSView) -> HUDCapsule? {
            if let c = v as? HUDCapsule,
               c.subviews.contains(where: { $0 is IconButton }) { return c }
            for s in v.subviews { if let c = findCapsule(s) { return c } }
            return nil
        }
        guard let capsule = findCapsule(content), let bar = capsule.superview else {
            return XCTFail("no capsule/bar")
        }
        let barRectInContent = bar.convert(bar.bounds, to: content)
        var colours = Set<String>()
        let scale = CGFloat(rep.pixelsWide) / content.bounds.width
        for x in stride(from: barRectInContent.minX + 2, to: barRectInContent.maxX - 2, by: 8) {
            for y in stride(from: barRectInContent.minY + 2, to: barRectInContent.maxY - 2, by: 6) {
                // bitmap y is flipped relative to view coords
                let px = Int(x * scale)
                let py = Int((content.bounds.height - y) * scale)
                if let c = rep.colorAt(x: px, y: py) {
                    colours.insert(String(format: "%.2f-%.2f-%.2f",
                                          c.redComponent, c.greenComponent, c.blueComponent))
                }
            }
        }
        print("RENDER-PROBE: bar rect \(barRectInContent), distinct colours in band: \(colours.count)")
        print("RENDER-PROBE: png at /tmp/imagegrab-render-probe.png")
        // A visible capsule + icons must yield well over 2 colours in the band.
        XCTAssertGreaterThan(colours.count, 2,
            "annotation band renders as (near-)uniform — capsule/icons not drawing")
    }
}
