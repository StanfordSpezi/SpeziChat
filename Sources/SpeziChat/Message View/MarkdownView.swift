//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import SwiftUI
import Textual


/// Renders Markdown-formatted text using the styling shared by all chat messages.
struct MarkdownView: View {
    let text: String

    var body: some View {
        StructuredText(markdown: text)
            .textual.inlineStyle(
                InlineStyle.gitHub
                    .code(.monospaced, .fontScale(0.85), .backgroundColor(.clear))
            )
            .textual.structuredTextStyle(.gitHub)
    }
}
