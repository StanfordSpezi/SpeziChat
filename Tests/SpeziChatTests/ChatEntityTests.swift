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


/// Uses the deprecated API from a deprecated context, which keeps the tests free of deprecation warnings.
@available(*, deprecated)
private enum LegacyAPI {
    static let assistant: ChatEntity.Role = .assistant
    static let assistantToolCall: ChatEntity.Role = .assistantToolCall
    static let assistantToolResponse: ChatEntity.Role = .assistantToolResponse

    static func entity(role: ChatEntity.Role, content: String) -> ChatEntity {
        ChatEntity(role: role, content: content)
    }
}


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

    @Test(arguments: [
        (#"{"user":{}}"#, ChatEntity.Role.user),
        (#"{"assistant":{}}"#, .assistant(.response)),
        (#"{"assistantToolCall":{}}"#, .assistant(.toolCall)),
        (#"{"assistantToolResponse":{}}"#, .assistant(.toolResponse)),
        (#"{"hidden":{"type":{"name":"unknown"}}}"#, .hidden(type: .unknown))
    ])
    func decodesLegacyFormat(encodedRole: String, expectedRole: ChatEntity.Role) throws {
        let json = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","date":0,"role":\#(encodedRole),"content":"Legacy **Message**","complete":true}"#
        let decoded = try JSONDecoder().decode(ChatEntity.self, from: Data(json.utf8))
        #expect(decoded.role == expectedRole)
        #expect(decoded.content == .text("Legacy **Message**"))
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

    @Test
    func text() {
        #expect(ChatEntity.Content.text("**Hello** World").text == "**Hello** World")
        #expect(ChatEntity.Content.text(" ").text == " ")
        #expect(ChatEntity.Content.text("").text == nil)
    }

    @Test
    func append() {
        var content = ChatEntity.Content.text("")
        content.append("**Hello**")
        content.append(" World"[...])
        #expect(content == .text("**Hello** World"))
    }

    @Test
    @available(*, deprecated)
    func deprecatedInitializerCreatesTextContent() {
        let entity = LegacyAPI.entity(role: .user, content: "Hello")
        #expect(entity.role == .user)
        #expect(entity.content == .text("Hello"))
    }

    @Test
    @available(*, deprecated)
    func deprecatedRolesMapToAssistantKinds() {
        #expect(LegacyAPI.assistant == .assistant(.response))
        #expect(LegacyAPI.assistantToolCall == .assistant(.toolCall))
        #expect(LegacyAPI.assistantToolResponse == .assistant(.toolResponse))
    }
}
