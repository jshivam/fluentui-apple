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

	func testStackPassesLeadingImageAndOnAppearToItsBar() throws {
		let image = makeImage()
		let configuration = MessageBarConfigurationObject()
		configuration.title = "Title"
		configuration.leadingImage = image
		configuration.leadingImageAccessibilityLabel = accessibilityLabel
		configuration.onAppear = {}
		let stack = MessageBarStackHostingView()
		stack.addBar(barID: 1, configuration: configuration)
		stack.addBar(barID: 2, configuration: MessageBarConfigurationObject())

		let bars = try XCTUnwrap(Mirror(reflecting: stack).descendant("viewModel") as? MessageBarStackViewModel).bars
		XCTAssertEqual(bars.count, 2)
		XCTAssertTrue(bars[0].configuration.leadingImage === image)
		XCTAssertEqual(bars[0].configuration.leadingImageAccessibilityLabel, accessibilityLabel)
		XCTAssertNotNil(bars[0].configuration.onAppear)
		XCTAssertNil(bars[1].configuration.leadingImage)
		XCTAssertNil(bars[1].configuration.leadingImageAccessibilityLabel)
		XCTAssertNil(bars[1].configuration.onAppear)
	}

	func testOnAppearIsCalledOncePerShow() throws {
		let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 120), styleMask: .borderless, backing: .buffered, defer: false)
		window.isReleasedWhenClosed = false
		let contentView = try XCTUnwrap(window.contentView)
		let stack = MessageBarStackHostingView()
		stack.translatesAutoresizingMaskIntoConstraints = false
		contentView.addSubview(stack)
		NSLayoutConstraint.activate([
			stack.topAnchor.constraint(equalTo: contentView.topAnchor),
			stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
			stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor)
		])
		window.orderFrontRegardless()
		defer {
			window.orderOut(nil)
		}

		var appearanceCount = 0
		let configuration = MessageBarConfigurationObject()
		configuration.title = "Title"
		configuration.onAppear = {
			appearanceCount += 1
		}
		let otherConfiguration = MessageBarConfigurationObject()
		otherConfiguration.title = "Another message bar"
		stack.addBar(barID: 1, configuration: configuration)
		stack.addBar(barID: 2, configuration: otherConfiguration)

		stack.showBar(barID: 1)
		stack.updateLayout()
		XCTAssertTrue(waitUntil { appearanceCount == 1 }, "appeared \(appearanceCount) times on the first show")

		stack.hideBar(barID: 1)
		stack.updateLayout()
		XCTAssertTrue(waitUntil { stack.frame.height == 0 }, "the hidden bar didn't leave the stack")

		// Another bar showing with it doesn't make the bar appear again.
		stack.showBar(barID: 1)
		stack.showBar(barID: 2)
		stack.updateLayout()
		XCTAssertTrue(waitUntil { appearanceCount == 2 }, "appeared \(appearanceCount) times after the second show")
		waitUntil(timeout: 0.3) { appearanceCount > 2 }
		XCTAssertEqual(appearanceCount, 2)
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

	/// Runs the main run loop until the condition holds or the timeout passes, and returns whether the condition holds.
	@discardableResult
	private func waitUntil(timeout: TimeInterval = 5, _ condition: () -> Bool) -> Bool {
		let deadline = Date(timeIntervalSinceNow: timeout)
		while !condition(), Date() < deadline {
			RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.02))
		}
		return condition()
	}
}
