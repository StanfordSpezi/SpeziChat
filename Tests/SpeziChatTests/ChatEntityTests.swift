//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import SpeziChat
import Testing


struct ChatEntityTests {
    @Test(arguments: [
        ChatEntity.Role.user,
        .assistant(.response),
        .assistant(.toolCall),
        .assistant(.toolResponse),
        .assistant(.thinking(startDate: Date(timeIntervalSince1970: 0), endDate: Date(timeIntervalSince1970: 12))),
        .assistant(.thinking(startDate: nil, endDate: nil)),
        .hidden(type: .unknown)
    ])
    func codableRoundTrip(role: ChatEntity.Role) throws {
        let entity = ChatEntity(role: role, text: "**Hello** World", complete: false, date: Date(timeIntervalSince1970: 42))
        let decoded = try JSONDecoder().decode(ChatEntity.self, from: JSONEncoder().encode(entity))
        #expect(decoded == entity)
    }

    @Test
    func plainTextRemovesInlineMarkdown() {
        #expect(ChatEntity.Content.text("**Assistant** Message with `code`!").plainText == "Assistant Message with code!")
        #expect(ChatEntity.Content.text("Line 1\nLine 2").plainText == "Line 1\nLine 2")
    }

    @Test
    func isEmpty() {
        #expect(ChatEntity.Content.text("").isEmpty)
        #expect(ChatEntity.Content.text(" \n ").isEmpty)
        #expect(!ChatEntity.Content.text("Hi").isEmpty)
    }
}
