//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2025 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import Foundation
private import SwiftUI


extension ChatEntity.Content {
    /// Whether the content contains no visible text.
    var isEmpty: Bool {
        switch self {
        case .text(let text):
            text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }


    /// The content with all inline Markdown formatting removed, e.g., for speech output.
    var plainText: String {
        switch self {
        case .text(let text):
            let options = AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .inlineOnlyPreservingWhitespace,
                failurePolicy: .returnPartiallyParsedIfPossible
            )
            return (try? AttributedString(markdown: text, options: options)).map { String($0.characters) } ?? text
        }
    }


    /// Copies the (Markdown) content to the system pasteboard.
    @MainActor
    func copyToPasteboard() {
        switch self {
        case .text(let text):
            #if canImport(UIKit)
            UIPasteboard.general.string = text
            #elseif canImport(AppKit)
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
            #endif
        }
    }
}
