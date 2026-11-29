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


/// The shape of a chat bubble created by ``MessageStyleModifier``, used to clip the context menu preview to the bubble.
private struct MessageBubbleShape: Shape {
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
                StructuredText(markdown: message.content)
                    .textual.structuredTextStyle(.gitHub)
                    .textual.textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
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
                            message.copyToPasteboard()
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


/// Adds a context menu (and matching accessibility actions) to a chat message bubble, allowing users to copy, select, and speak the message.
private struct MessageActionsModifier: ViewModifier {
    /// Shared across all messages so that only a single message is spoken at a time.
    @MainActor private static let speechSynthesizer = SpeechSynthesizer()

    let message: ChatEntity

    @State private var isSelectingText = false


    private var speechSynthesizer: SpeechSynthesizer {
        Self.speechSynthesizer
    }

    @ViewBuilder private var menuItems: some View {
        Button {
            message.copyToPasteboard()
        } label: {
            Label(LocalizedStringResource("Copy", bundle: .module), systemImage: "doc.on.doc")
        }
        Button {
            isSelectingText = true
        } label: {
            Label(LocalizedStringResource("Select Text", bundle: .module), systemImage: "character.cursor.ibeam")
        }
        if speechSynthesizer.isSpeaking {
            Button {
                speechSynthesizer.stop()
            } label: {
                Label(LocalizedStringResource("Stop Speaking", bundle: .module), systemImage: "speaker.slash")
            }
        } else {
            Button {
                speak()
            } label: {
                Label(LocalizedStringResource("Speak", bundle: .module), systemImage: "speaker.wave.3")
            }
        }
    }


    func body(content: Content) -> some View {
        content
            #if !os(macOS)
            .contentShape(.contextMenuPreview, MessageBubbleShape())
            #endif
            .contextMenu {
                menuItems
            }
            .accessibilityAction(named: Text("Copy", bundle: .module)) {
                message.copyToPasteboard()
            }
            .accessibilityAction(named: Text("Select Text", bundle: .module)) {
                isSelectingText = true
            }
            .accessibilityAction(named: Text("Speak", bundle: .module)) {
                speak()
            }
            .sheet(isPresented: $isSelectingText) {
                MessageTextSelectionSheet(message: message)
            }
    }

    private func speak() {
        speechSynthesizer.stop()
        speechSynthesizer.speak(message.plainTextContent)
    }
}


extension View {
    /// Adds a context menu with copy, select, and speak actions for the passed ``ChatEntity`` to a chat message bubble.
    func messageActions(for message: ChatEntity) -> some View {
        modifier(MessageActionsModifier(message: message))
    }
}
