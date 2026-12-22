import AppKit
import XCTest
@testable import MacSettingsUI

final class MacSettingsUITests: XCTestCase {
    private let visible = NSRect(x: 0, y: 57, width: 1512, height: 892)

    func testMenuPanelTopStaysUnderMenuBarWhenHeightChanges() {
        let item = NSRect(x: 900, y: 949, width: 34, height: 33)
        for height: CGFloat in [354, 144, 166] {
            let frame = MenuPanelController.frame(size: NSSize(width: 340, height: height), item: item, visible: visible)
            XCTAssertEqual(frame, NSRect(x: 900, y: 949 - height, width: 340, height: height))
        }
    }

    func testMenuPanelStaysInsideScreen() {
        let item = NSRect(x: 1450, y: 949, width: 34, height: 33)
        let frame = MenuPanelController.frame(size: NSSize(width: 340, height: 2000), item: item, visible: visible)
        XCTAssertEqual(frame.maxX, visible.maxX - 6)
        XCTAssertGreaterThanOrEqual(frame.minY, visible.minY)
    }

    func testSliderSnapsToStepAndStaysInRange() {
        XCTAssertEqual(SettingsSliderRow.snap(1.26, step: 0.5, in: 0...3), 1.5)
        XCTAssertEqual(SettingsSliderRow.snap(9, step: 1, in: 0...3), 3)
    }
}
