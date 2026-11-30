//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2023 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

public import Foundation


/// Represents the basic building block of a Spezi ``Chat``.
///
/// A ``ChatEntity`` can be thought of as a single message entity within a ``Chat``
/// It consists of a ``ChatEntity/Role``, a unique identifier, a timestamp in the form of a `Date` as well as its ``ChatEntity/content``, e.g., text which can contain Markdown formatting.
/// Furthermore, the ``ChatEntity/complete`` flag indicates if the current state of the ``ChatEntity`` is final and the content will not be updated anymore.
///
/// ## Topics
///
/// ### Initializers
/// - ``init(role:text:complete:id:date:)``
/// - ``init(role:content:complete:id:date:)-(_,Content,_,_,_)``
public struct ChatEntity: Hashable, Identifiable, Codable, Sendable {
    /// Indicates which ``ChatEntity/Role`` is associated with a ``ChatEntity``.
    public enum Role: Hashable, Sendable {
        case user
        case assistant(AssistantMessageKind)
        case hidden(type: ChatEntity.HiddenMessageType)
        
        public enum AssistantMessageKind: Hashable, Codable, Sendable {
            case response
            case toolCall
            case toolResponse
            case thinking(startDate: Date?, endDate: Date?)
        }
        
        var rawValue: String {
            switch self {
            case .user:
                "user"
            case .assistant(.response):
                "assistant"
            case .assistant(.toolCall):
                "assistant_tool_call"
            case .assistant(.toolResponse):
                "assistant_tool_response"
            case .assistant(.thinking):
                "assistant_thinking"
            case .hidden(let type):
                "hidden_\(type.name)"
            }
        }
    }
    
    public enum Content: Hashable, Sendable {
        case text(String)
    }
    
    
    /// Unique identifier of the ``ChatEntity``.
    public var id: UUID
    
    /// The creation date of the ``ChatEntity``.
    public var date: Date
    
    /// ``ChatEntity/Role`` associated with the ``ChatEntity``.
    public var role: Role
    
    /// Content of the ``ChatEntity``.
    public var content: Content
    
    /// Indicates if the ``ChatEntity`` is complete and will not receive any additional content.
    public var complete: Bool
    
    
    /// Creates a ``ChatEntity`` which is the building block of a Spezi ``Chat``.
    ///
    /// - Parameters:
    ///    - role: ``ChatEntity/Role`` associated with the ``ChatEntity``.
    ///    - content: content of the ``ChatEntity``.
    ///    - complete: Indicates if the content of the ``ChatEntity`` is complete and will not receive any additional content. Defaults to `true`.
    ///    - id: Unique identifier of the ``ChatEntity``, defaults to a randomly assigned id.
    ///    - date: Timestamp on when the ``ChatEntity`` was originally created, defaults to the current time.
    public init(
        role: Role,
        content: Content,
        complete: Bool = true,
        id: UUID = .init(),
        date: Date = .now
    ) {
        self.role = role
        self.content = content
        self.complete = complete
        self.id = id
        self.date = date
    }
}


extension ChatEntity {
    /// Creates a `ChatEntity` with text content.
    ///
    /// - Parameters:
    ///    - role: ``ChatEntity/Role`` associated with the ``ChatEntity``.
    ///    - text: `String`-based content of the ``ChatEntity``. Can contain Markdown-formatted text.
    ///    - complete: Indicates if the content of the ``ChatEntity`` is complete and will not receive any additional content. Defaults to `true`.
    ///    - id: Unique identifier of the ``ChatEntity``, defaults to a randomly assigned id.
    ///    - date: Timestamp on when the ``ChatEntity`` was originally created, defaults to the current time.
    public init(
        role: Role,
        text: some StringProtocol,
        complete: Bool = true,
        id: UUID = UUID(),
        date: Date = .now
    ) {
        self.role = role
        self.content = .text(String(text))
        self.complete = complete
        self.id = id
        self.date = date
    }
}


extension ChatEntity.Content: Codable {
    private enum CodingKeys: CodingKey {
        case text
    }
    
    public init(from decoder: any Decoder) throws {
        // Chats encoded with earlier versions of SpeziChat store the content as a plain `String`.
        if let legacyText = try? decoder.singleValueContainer().decode(String.self) {
            self = .text(legacyText)
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let text = try? container.decode(String.self, forKey: .text) {
            self = .text(text)
        } else {
            throw DecodingError.keyNotFound(CodingKeys.text, .init(codingPath: [], debugDescription: "Unable to decode \(Self.self)"))
        }
    }
    
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .text(let text):
            try container.encode(text, forKey: .text)
        }
    }
}


extension ChatEntity.Role: Codable {
    /// The current encoding of a ``ChatEntity/Role``.
    private enum CodableRepresentation: Codable {
        case user
        case assistant(AssistantMessageKind)
        case hidden(type: ChatEntity.HiddenMessageType)
    }

    /// The encoding used by earlier versions of SpeziChat, before assistant messages were distinguished by their ``AssistantMessageKind``.
    private enum LegacyCodableRepresentation: Decodable {
        case user
        case assistant
        case assistantToolCall
        case assistantToolResponse
        case hidden(type: ChatEntity.HiddenMessageType)
    }


    public init(from decoder: any Decoder) throws {
        if let representation = try? CodableRepresentation(from: decoder) {
            switch representation {
            case .user: self = .user
            case .assistant(let kind): self = .assistant(kind)
            case .hidden(let type): self = .hidden(type: type)
            }
            return
        }
        switch try LegacyCodableRepresentation(from: decoder) {
        case .user: self = .user
        case .assistant: self = .assistant(.response)
        case .assistantToolCall: self = .assistant(.toolCall)
        case .assistantToolResponse: self = .assistant(.toolResponse)
        case .hidden(let type): self = .hidden(type: type)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        let representation: CodableRepresentation = switch self {
        case .user: .user
        case .assistant(let kind): .assistant(kind)
        case .hidden(let type): .hidden(type: type)
        }
        try representation.encode(to: encoder)
    }
}
