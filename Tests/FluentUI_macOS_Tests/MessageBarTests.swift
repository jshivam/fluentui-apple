//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License.
//

import AppKit
import SwiftUI
import XCTest
@testable import FluentUI_macos

@MainActor
class MessageBarTests: XCTestCase {
	func testBarWithoutLeadingImageShowsWarningTriangle() {
		let configuration = MessageBarConfiguration(title: "Title", message: "Message", hasCloseButton: true, onCloseCallback: {})
		let body = MessageBar(configuration).body

		XCTAssertTrue(viewTree(body, contains: { ($0 as? String) == warningTriangleSymbolName }))
		XCTAssertFalse(viewTree(body, contains: { $0 is NSImage }))
	}

	func testLeadingImageReplacesWarningTriangle() {
		let image = makeImage()
		let configuration = MessageBarConfiguration(title: "Title",
		                                            message: "Message",
		                                            leadingImage: image,
		                                            leadingImageAccessibilityLabel: accessibilityLabel,
		                                            hasCloseButton: true,
		                                            onCloseCallback: {})
		let body = MessageBar(configuration).body

		XCTAssertFalse(viewTree(body, contains: { ($0 as? String) == warningTriangleSymbolName }))
		XCTAssertTrue(viewTree(body, contains: { ($0 as AnyObject) === image }))
		XCTAssertTrue(viewTree(body, contains: { ($0 as? String) == accessibilityLabel }))
	}

	func testStackPassesLeadingImageToItsBar() throws {
		let image = makeImage()
		let configuration = MessageBarConfigurationObject()
		configuration.title = "Title"
		configuration.leadingImage = image
		configuration.leadingImageAccessibilityLabel = accessibilityLabel
		let stack = MessageBarStackHostingView()
		stack.addBar(barID: 1, configuration: configuration)
		stack.addBar(barID: 2, configuration: MessageBarConfigurationObject())

		let bars = try XCTUnwrap(Mirror(reflecting: stack).descendant("viewModel") as? MessageBarStackViewModel).bars
		XCTAssertEqual(bars.count, 2)
		XCTAssertTrue(bars[0].configuration.leadingImage === image)
		XCTAssertEqual(bars[0].configuration.leadingImageAccessibilityLabel, accessibilityLabel)
		XCTAssertNil(bars[1].configuration.leadingImage)
		XCTAssertNil(bars[1].configuration.leadingImageAccessibilityLabel)
	}

	private let warningTriangleSymbolName: String = "exclamationmark.triangle"
	private let accessibilityLabel: String = "Custom icon"

	private func makeImage() -> NSImage {
		let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
			NSColor.black.setFill()
			rect.fill()
			return true
		}
		image.isTemplate = true
		return image
	}

	/// Whether the value, or any value inside it, matches. SwiftUI views are values, so a bar's body holds the images, symbol names and
	/// accessibility labels it shows.
	private func viewTree(_ value: Any, contains match: (Any) -> Bool, depth: Int = 0) -> Bool {
		if match(value) {
			return true
		}
		guard depth < 64 else {
			return false
		}
		return Mirror(reflecting: value).children.contains { viewTree($0.value, contains: match, depth: depth + 1) }
	}
}
