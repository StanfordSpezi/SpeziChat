//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

public import Foundation


extension ChatEntity {
    /// Creates a ``ChatEntity`` with text content.
    @available(*, deprecated, renamed: "init(role:text:complete:id:date:)")
    public init(
        role: Role,
        content: some StringProtocol,
        complete: Bool = true,
        id: UUID = UUID(),
        date: Date = .now
    ) {
        self.init(role: role, text: content, complete: complete, id: id, date: date)
    }
}


extension ChatEntity.Role {
    /// A response of the assistant.
    ///
    /// - Important: In a `switch`, `case .assistant:` matches every ``ChatEntity/Role/assistant(_:)`` message, including tool calls and responses.
    @available(*, deprecated, message: "Use .assistant(.response)") public static var assistant: Self {
        .assistant(.response)
    }

    /// A tool call of the assistant.
    @available(*, deprecated, message: "Use .assistant(.toolCall)") public static var assistantToolCall: Self {
        .assistant(.toolCall)
    }

    /// The response to a tool call of the assistant.
    @available(*, deprecated, message: "Use .assistant(.toolResponse)") public static var assistantToolResponse: Self {
        .assistant(.toolResponse)
    }
}
