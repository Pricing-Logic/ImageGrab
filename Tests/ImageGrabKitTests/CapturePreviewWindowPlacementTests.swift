import AppKit
import XCTest
@testable import ImageGrabKit

@MainActor
final class CapturePreviewWindowPlacementTests: XCTestCase {
    func testCenteredWindowRectOnPrimaryScreenOrigin() {
        let screenFrame = NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let windowSize = NSSize(width: 800, height: 600)

        let rect = CapturePreviewWindow.centeredWindowRect(
            screenFrame: screenFrame,
            windowSize: windowSize
        )

        XCTAssertEqual(rect.midX, screenFrame.midX)
        XCTAssertEqual(rect.midY, screenFrame.midY)
        XCTAssertEqual(rect.size, windowSize)
    }

    func testCenteredWindowRectOnScreenLeftOfPrimary() {
        let screenFrame = NSRect(x: -1800, y: 500, width: 1600, height: 900)
        let windowSize = NSSize(width: 800, height: 600)

        let rect = CapturePreviewWindow.centeredWindowRect(
            screenFrame: screenFrame,
            windowSize: windowSize
        )

        XCTAssertEqual(rect.midX, screenFrame.midX)
        XCTAssertEqual(rect.midY, screenFrame.midY)
        XCTAssertEqual(rect.size, windowSize)
    }

    func testCenteredWindowRectOnScreenRightOfPrimary() {
        let screenFrame = NSRect(x: 2056, y: 0, width: 2560, height: 1440)
        let windowSize = NSSize(width: 1200, height: 900)

        let rect = CapturePreviewWindow.centeredWindowRect(
            screenFrame: screenFrame,
            windowSize: windowSize
        )

        XCTAssertEqual(rect.midX, screenFrame.midX)
        XCTAssertEqual(rect.midY, screenFrame.midY)
        XCTAssertEqual(rect.size, windowSize)
    }
}
