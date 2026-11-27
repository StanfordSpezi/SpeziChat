//
// This source file is part of the Stanford Spezi open source project
//
// SPDX-FileCopyrightText: 2025 Stanford University and the project authors (see CONTRIBUTORS.md)
//
// SPDX-License-Identifier: MIT
//

import SpeziSpeechSynthesizer
import SwiftUI
import Textual


/// Speech output for individual chat messages.
///
/// A single synthesizer is shared across all messages so that only one message is spoken at a time.
@MainActor
enum MessageSpeechOutput {
    static let synthesizer = SpeechSynthesizer()

    static var isSpeaking: Bool {
        synthesizer.isSpeaking
    }

    static func speak(_ message: ChatEntity) {
        synthesizer.stop()
        synthesizer.speak(message.content.plainText)
    }

    static func stop() {
        synthesizer.stop()
    }
}


/// The shape of a chat bubble created by ``MessageStyleModifier``, used to clip the context menu preview to the bubble.
struct MessageBubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        RoundedRectangle(cornerRadius: MessageStyleModifier.cornerRadius)
            .path(in: rect.insetBy(dx: MessageStyleModifier.outerHorizontalPadding, dy: 0))
    }
}


/// Displays the content of a ``ChatEntity`` in a sheet, allowing users to select and copy parts of it.
private struct MessageTextSelectionSheet: View {
    let message: ChatEntity

    @Environment(\.dismiss) private var dismiss


    var body: some View {
        NavigationStack {
            ScrollView {
                switch message.content {
                case .text(let text):
                    MarkdownView(text: text)
                        .textual.textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
            }
            .navigationTitle(Text("Select Text", bundle: .module))
            #if !os(macOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Cancel", bundle: .module)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        message.content.copyToPasteboard()
                        dismiss()
                    } label: {
                        Text("Copy", bundle: .module)
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 300)
        #endif
    }
}


/// Adds a context menu (and matching accessibility actions) to a chat message, allowing users to copy, select, and speak the message.
private struct MessageActionsModifier<PreviewShape: Shape>: ViewModifier {
    let message: ChatEntity
    let previewShape: PreviewShape

    @State private var isSelectingText = false


    @ViewBuilder private var menuItems: some View {
        Button {
            message.content.copyToPasteboard()
        } label: {
            Label(LocalizedStringResource("Copy", bundle: .module), systemImage: "document.on.document")
        }
        Button {
            isSelectingText = true
        } label: {
            Label(LocalizedStringResource("Select Text", bundle: .module), systemImage: "character.cursor.ibeam")
        }
        if MessageSpeechOutput.isSpeaking {
            Button {
                MessageSpeechOutput.stop()
            } label: {
                Label(LocalizedStringResource("Stop Speaking", bundle: .module), systemImage: "speaker.slash")
            }
        } else {
            Button {
                MessageSpeechOutput.speak(message)
            } label: {
                Label(LocalizedStringResource("Speak", bundle: .module), systemImage: "speaker.wave.2")
            }
        }
    }


    func body(content: Content) -> some View {
        content
            #if !os(macOS)
            .contentShape(.contextMenuPreview, previewShape)
            #endif
            .contextMenu {
                menuItems
            }
            .accessibilityAction(named: Text("Copy", bundle: .module)) {
                message.content.copyToPasteboard()
            }
            .accessibilityAction(named: Text("Select Text", bundle: .module)) {
                isSelectingText = true
            }
            .accessibilityAction(named: Text("Speak", bundle: .module)) {
                MessageSpeechOutput.speak(message)
            }
            .sheet(isPresented: $isSelectingText) {
                MessageTextSelectionSheet(message: message)
            }
    }
}


extension View {
    /// Adds a context menu with copy, select, and speak actions for the passed ``ChatEntity``.
    ///
    /// - Parameters:
    ///   - message: The message the actions operate on.
    ///   - previewShape: The shape used to highlight the message while the context menu is shown.
    func messageActions(for message: ChatEntity, previewShape: some Shape = MessageBubbleShape()) -> some View {
        modifier(MessageActionsModifier(message: message, previewShape: previewShape))
    }
}
