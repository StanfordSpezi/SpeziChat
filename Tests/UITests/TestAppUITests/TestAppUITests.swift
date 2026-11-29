//
// This source file is part of the Stanford Spezi open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions


@MainActor
class TestAppUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        try super.setUpWithError()
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--testMode"]
        app.launch()
    }
    
    
    func testChat() throws {
        let app = XCUIApplication()
        
        XCTAssert(app.staticTexts["SpeziChat"].waitForExistence(timeout: 1))
        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 1))
        
        try app.textFields["Message Input Textfield"].enter(value: "User Message!", options: [.disableKeyboardDismiss])
        XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 2))
        app.buttons["Send Message"].tap()
        // The test app responds after 3 seconds; check for the typing indicator before anything else to not miss it.
        XCTAssert(app.otherElements["Typing Indicator"].waitForExistence(timeout: 2))
        XCTAssert(app.staticTexts["User Message!"].exists)
        XCTAssert(app.otherElements["Typing Indicator"].waitForNonExistence(timeout: 9))
        XCTAssert(app.staticTexts["Assistant Message Response!"].waitForExistence(timeout: 2))
    }
    
    
    func testChatExport() throws {  // swiftlint:disable:this function_body_length
        // Skip chat export test on visionOS and macOS
        #if os(visionOS)
        throw XCTSkip("VisionOS is unstable and are skipped at the moment")
        #elseif os(macOS)
        throw XCTSkip("macOS export to a file is not possible (regular sharesheet is)")
        #endif

        let app = XCUIApplication()
        let filesApp = XCUIApplication(bundleIdentifier: "com.apple.DocumentsApp")
        let maxRetries = 10
        
        for _ in 0...maxRetries {
            app.launchArguments = ["--testMode"]
            app.launch()

            XCTAssert(app.staticTexts["SpeziChat"].waitForExistence(timeout: 1))
            
            // Entering dummy chat value
            XCTAssert(app.staticTexts["SpeziChat"].waitForExistence(timeout: 1))
            try app.textFields["Message Input Textfield"].enter(value: "User Message!", options: [.disableKeyboardDismiss])
            XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 5))
            app.buttons["Send Message"].tap()
            
            sleep(1)
            XCTAssert(app.staticTexts["Assistant Message Response!"].waitForExistence(timeout: 5))
            
            // Export chat via share sheet button
            XCTAssert(app.buttons["Export the Chat"].waitForExistence(timeout: 2))
            app.buttons["Export the Chat"].tap()
            
            // Store exported chat in Files
            #if os(visionOS)
            // On visionOS the "Save to files" button has no label
            XCTAssert(app.cells["XCElementSnapshotPrivilegedValuePlaceholder"].waitForExistence(timeout: 10))
            app.cells["XCElementSnapshotPrivilegedValuePlaceholder"].tap()
            #else
            XCTAssert(app.staticTexts["Save to Files"].waitForExistence(timeout: 10))
            sleep(1) // we need to wait a little, since the check above will already resolve while the button is still being
            // animated into position. if we tap too early it'll sometimes miss.
            // On iPad the share sheet is a small popover, and "Save to Files" can be outside its visible area.
            let saveToFiles = app.cells["Save to Files"]
            if !saveToFiles.isHittable {
                app.otherElements["shareSheet.activity.contentView"].swipeUp()
                sleep(1)
            }
            saveToFiles.tap()
            #endif

            sleep(3)

            // Select "On My iPhone / iPad" directory, if necessary
            let predicate = NSPredicate(format: "label BEGINSWITH[c] %@", "On My")
            let matchingStaticTexts = app.staticTexts.containing(predicate)
            matchingStaticTexts.allElementsBoundByIndex.first?.tap()

            XCTAssert(app.buttons["Save"].waitForExistence(timeout: 5))
            app.buttons["Save"].tap()
            sleep(10)    // Wait until file is saved
            
            if app.staticTexts["Replace Existing Items?"].waitForExistence(timeout: 5) {
                #if os(visionOS)
                XCTFail("""
                On VisionOS, replacing files is very buggy, often leading to a complete freeze of the 'Save to Files' window.
                Please ensure that all already existing chat export files are deleted when executing the UI test.
                """)
                #endif
                XCTAssert(app.buttons["Replace"].waitForExistence(timeout: 2))
                app.buttons["Replace"].tap()
                sleep(3)    // Wait until file is saved
            }
            
            // Wait until share sheet closed and back on the chat screen
            XCTAssert(app.staticTexts["SpeziChat"].waitForExistence(timeout: 10))
            
            // Launch the Files app
            filesApp.launch()
            
            // Handle already open files
            if filesApp.buttons["Done"].waitForExistence(timeout: 2) {
                filesApp.buttons["Done"].tap()
            }
            
            // Check if file exists - If not, try the export procedure again
            // Saving to files is very flakey on the runners, needs multiple attempts to succeed
            if filesApp.staticTexts["Exported Chat"].waitForExistence(timeout: 2) {
                break
            }
        }
        
        // Open File
        XCTAssert(filesApp.staticTexts["Exported Chat"].waitForExistence(timeout: 2))
        XCTAssert(filesApp.collectionViews["File View"].cells["Exported Chat, pdf"].waitForExistence(timeout: 2))
        
        XCTAssert(filesApp.collectionViews["File View"].cells["Exported Chat, pdf"].images.firstMatch.waitForExistence(timeout: 2))
        filesApp.collectionViews["File View"].cells["Exported Chat, pdf"].tap()
        
        // Check if PDF contains certain chat message
        let predicate = NSPredicate(format: "label CONTAINS[c] %@", "User Message!")
        #if os(visionOS)
        let fileView = XCUIApplication(bundleIdentifier: "com.apple.MRQuickLook")
        XCTAssert(fileView.otherElements.containing(predicate).firstMatch.waitForExistence(timeout: 5))
        #elseif os(iOS)
        if #available(iOS 26, *) {
            let preview = XCUIApplication(bundleIdentifier: "com.apple.Preview")
            guard preview.wait(for: .runningForeground, timeout: 3.0) else {
                throw XCTSkip("The Preview App seems to fail on iOS 26 simulators; please double-check with furhter updates and re-activate.")
            }
            XCTAssert(preview.staticTexts.matching(predicate).firstMatch.waitForExistence(timeout: 10))
        } else {
            XCTAssert(filesApp.otherElements.containing(predicate).firstMatch.waitForExistence(timeout: 10))
            // Close File in Files App
            XCTAssert(filesApp.buttons["Done"].waitForExistence(timeout: 2))
            filesApp.buttons["Done"].tap()
        }
        #endif
    }
    
    func testChatSpeechOutput() throws {
        let app = XCUIApplication()
        
        XCTAssert(app.staticTexts["SpeziChat"].waitForExistence(timeout: 1))
        XCTAssert(app.buttons["Speaker strikethrough"].waitForExistence(timeout: 2))
        XCTAssert(!app.buttons["Speaker"].waitForExistence(timeout: 2))

        #if os(macOS)
        app.buttons["Speaker strikethrough"].firstMatch.tap()   // on macOS, need to match for first speaker that is found
        #else
        app.buttons["Speaker strikethrough"].tap()
        #endif
        
        XCTAssert(!app.buttons["Speaker strikethrough"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Speaker"].waitForExistence(timeout: 2))
    }
    
    func testMessageContextMenu() throws {
        #if os(macOS) || os(visionOS)
        throw XCTSkip("Context menu interaction is only tested on iOS")
        #endif

        let app = XCUIApplication()

        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 2))

        // Context menu offers copy, select, and speak actions
        app.staticTexts["Assistant Message!"].press(forDuration: 1)
        XCTAssert(app.buttons["Select Text"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.buttons.matching(identifier: "Copy").count, 2) // action row + context menu
        XCTAssertEqual(app.buttons.matching(identifier: "Speak").count, 2)

        // Select Text opens a sheet with the message content, which can be copied
        app.buttons["Select Text"].tap()
        XCTAssert(app.navigationBars["Select Text"].waitForExistence(timeout: 2))
        XCTAssert(app.navigationBars["Select Text"].buttons["Cancel"].exists)
        app.navigationBars["Select Text"].buttons["Copy"].tap()
        XCTAssert(app.navigationBars["Select Text"].waitForNonExistence(timeout: 2))

        // Copied content can be pasted into the message input
        let textField = app.textFields["Message Input Textfield"]
        textField.tap()
        textField.press(forDuration: 1)
        XCTAssert(app.menuItems["Paste"].waitForExistence(timeout: 2))
        app.menuItems["Paste"].tap()
        XCTAssertEqual(textField.value as? String, "**Assistant** Message!")

        // User messages offer the same context menu
        XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 2))
        app.buttons["Send Message"].tap()
        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 2))
        let userMessage = app.staticTexts.matching(identifier: "Assistant Message!").element(boundBy: 1)
        XCTAssert(userMessage.waitForExistence(timeout: 2))
        userMessage.press(forDuration: 1)
        XCTAssert(app.buttons["Select Text"].waitForExistence(timeout: 2))
    }

    func testMessageActionRow() throws {
        let app = XCUIApplication()

        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 2))

        // Copy from the action row below the assistant message
        XCTAssert(app.buttons["Copy"].waitForExistence(timeout: 2))
        app.buttons["Copy"].tap()

        // Speak toggles to "Stop Speaking" while the message is spoken
        XCTAssert(app.buttons["Speak"].exists)
        app.buttons["Speak"].tap()
        XCTAssert(app.buttons["Stop Speaking"].waitForExistence(timeout: 5))
        app.buttons["Stop Speaking"].tap()
        XCTAssert(app.buttons["Speak"].waitForExistence(timeout: 5))

        // Share presents the share sheet
        XCTAssert(app.buttons["Share"].exists)
    }

    func testThinking() throws {
        let app = XCUIApplication()

        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 2))

        try app.textFields["Message Input Textfield"].enter(value: "Tell me a story", options: [.disableKeyboardDismiss])
        XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 2))
        app.buttons["Send Message"].tap()

        let thinking = NSPredicate(format: "label BEGINSWITH %@", "Thinking…")
        XCTAssert(app.buttons.matching(thinking).firstMatch.waitForExistence(timeout: 6))

        // Once complete, the (empty) thoughts can no longer be opened
        let thought = NSPredicate(format: "label BEGINSWITH %@", "Thought for")
        let thoughtButton = app.buttons.matching(thought).firstMatch
        XCTAssert(thoughtButton.waitForExistence(timeout: 6))
        XCTAssertFalse(thoughtButton.isEnabled)

        XCTAssert(app.staticTexts["The Last Cartographer"].waitForExistence(timeout: 5))
    }

    func testThinkingThoughts() throws {
        let app = XCUIApplication()
        let thoughts = "The user wants me to think it over."
        let dismissButton = app.buttons.matching(NSPredicate(format: "label IN %@", ["Close", "Dismiss"])).firstMatch

        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 2))

        try app.textFields["Message Input Textfield"].enter(value: "Think about it", options: [.disableKeyboardDismiss])
        XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 2))
        app.buttons["Send Message"].tap()

        // While thinking, the sheet shows a placeholder until the thoughts arrive.
        let thinkingButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Thinking…")).firstMatch
        XCTAssert(thinkingButton.waitForExistence(timeout: 6))
        thinkingButton.tap()
        XCTAssert(app.staticTexts["Still Thinking…"].waitForExistence(timeout: 2))
        XCTAssert(app.staticTexts[thoughts].waitForExistence(timeout: 8))
        XCTAssert(dismissButton.waitForExistence(timeout: 2))
        dismissButton.tap()
        XCTAssert(app.staticTexts[thoughts].waitForNonExistence(timeout: 2))

        // Once complete, the thoughts can be opened again.
        let thoughtButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Thought for")).firstMatch
        XCTAssert(thoughtButton.waitForExistence(timeout: 2))
        XCTAssert(thoughtButton.isEnabled)
        thoughtButton.tap()
        XCTAssert(app.staticTexts[thoughts].waitForExistence(timeout: 2))
        XCTAssert(dismissButton.waitForExistence(timeout: 2))
        dismissButton.tap()

        XCTAssert(app.staticTexts["Assistant Message Response!"].waitForExistence(timeout: 5))
    }

    func testLegacyMessageInput() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--testMode", "--legacyMessageInput"]
        app.launch()

        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 2))

        try app.textFields["Message Input Textfield"].enter(value: "User Message!", options: [.disableKeyboardDismiss])
        XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 2))
        app.buttons["Send Message"].tap()

        XCTAssert(app.staticTexts["User Message!"].waitForExistence(timeout: 2))
        XCTAssert(app.staticTexts["Assistant Message Response!"].waitForExistence(timeout: 10))
    }

    func testFunctionCallAndResponse() throws {
        let app = XCUIApplication()
        
        XCTAssert(app.staticTexts["SpeziChat"].waitForExistence(timeout: 1))
        XCTAssert(app.staticTexts["Assistant Message!"].waitForExistence(timeout: 1))
        
        try app.textFields["Message Input Textfield"].enter(value: "Call some function", options: [.disableKeyboardDismiss])
        XCTAssert(app.buttons["Send Message"].waitForExistence(timeout: 5))
        app.buttons["Send Message"].tap()
        
        sleep(5)
        
        XCTAssert(app.staticTexts["call_test_func({ test: true })"].waitForExistence(timeout: 2))
        XCTAssert(app.staticTexts["{ some: response }"].waitForExistence(timeout: 2))
        XCTAssert(app.staticTexts["Assistant Message Response!"].waitForExistence(timeout: 2))
    }
}
