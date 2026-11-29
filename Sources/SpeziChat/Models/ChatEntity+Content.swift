//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import Foundation


extension ChatEntity.Content {
    /// The content's Markdown-formatted text, or `nil` if the content has no text.
    public var text: String? {
        switch self {
        case .text(let text):
            text.isEmpty ? nil : text
        }
    }

    /// Whether there is nothing to show, i.e., the content has no text other than whitespace.
    public var isEmpty: Bool {
        switch self {
        case .text(let text):
            text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }


    /// Adds text to the end of the content, e.g., the next piece of a streamed response.
    public mutating func append(_ text: some StringProtocol) {
        switch self {
        case .text(let existing):
            self = .text(existing + text)
        }
    }
}
