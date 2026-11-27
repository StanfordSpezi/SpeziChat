//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2025 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import Foundation
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif


extension ChatEntity {
    /// The content of the ``ChatEntity`` with all Markdown formatting removed, e.g., for speech output.
    var plainTextContent: String {
        String(attributedContent.characters)
    }


    /// Copies the (Markdown) content of the ``ChatEntity`` to the system pasteboard.
    @MainActor
    func copyToPasteboard() {
        #if canImport(UIKit)
        UIPasteboard.general.string = content
        #elseif canImport(AppKit)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(content, forType: .string)
        #endif
    }
}
