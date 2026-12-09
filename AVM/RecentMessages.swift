// RecentMessages.swift
// Guest House — accessible virtual machines
//
// Recent Messages (2026-12-09, WCAG audit W1 and F7, criteria 4.1.3 and
// 1.1.1; W2, criteria 2.2.3 and 2.2.4). Guest House says its results and
// errors aloud, and until now a line that was missed, or said by the system
// voice where no braille display gets it, was gone except from the log.
// Announcer keeps the last 100 as text; this window lists them, newest
// first, one row each, so VoiceOver and a braille display read them line by
// line. Each row says its time and its kind in words. Window menu, Recent
// Messages, Command-Shift-J.

import AppKit
import SwiftUI

@MainActor
enum RecentMessages {
    private static var window: NSWindow?

    static func show() {
        if window == nil {
            let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 620, height: 480),
                                 styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                 backing: .buffered, defer: false)
            panel.title = "Recent Messages"
            panel.isReleasedWhenClosed = false
            panel.contentMinSize = NSSize(width: 360, height: 280)
            panel.contentView = NSHostingView(rootView: RecentMessagesView { window?.close() })
            panel.center()
            window = panel
        }
        AVMLog.write("Guest House: Recent Messages — window shown with \(Announcer.shared.recentMessages.count) message(s)")
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// Every message, newest first, a line each, for the clipboard.
    static func allAsText(_ messages: [Announcer.Message]) -> String {
        messages.reversed().map { $0.line() }.joined(separator: "\n")
    }
}

struct RecentMessagesView: View {
    let close: () -> Void
    @ObservedObject private var announcer = Announcer.shared
    @State private var selection: Int?

    var body: some View {
        // Newest first.
        let messages = Array(announcer.recentMessages.reversed())
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Messages")
                .font(TextSize.font(.title2))
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h1)
            Text("Everything Guest House has said since it opened, newest first, up to \(Announcer.recentLimit) messages. Each one starts with its time and its kind: Success, Failure or Information.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            if messages.isEmpty {
                Text("Guest House has not said anything yet.")
                    .font(TextSize.font(.body))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                List(messages, selection: $selection) { message in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(message.heading())
                            .font(TextSize.font(.headline))
                        Text(message.text)
                            .font(TextSize.font(.body))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // One line for VoiceOver and braille: time, kind, words.
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(message.line())
                }
                .listStyle(.inset)
                .accessibilityLabel("Recent messages, newest first")
                // Command-C copies the selected message.
                .onCopyCommand {
                    guard let chosen = messages.first(where: { $0.id == selection }) else { return [] }
                    return [NSItemProvider(object: chosen.line() as NSString)]
                }
            }
            HStack {
                Button("Copy All") {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(RecentMessages.allAsText(announcer.recentMessages), forType: .string)
                    Announcer.shared.announce(messages.count == 1
                        ? "1 message is copied to the clipboard."
                        : "\(messages.count) messages are copied to the clipboard.", tone: .success)
                }
                .disabled(messages.isEmpty)
                .accessibilityHint("Copies every message in this list to the clipboard as text, a line each")
                Button("Say Last Message Again") { Announcer.shared.sayLastMessageAgain() }
                    .disabled(messages.isEmpty)
                    .accessibilityHint("Command-Option-Shift-A, from anywhere in Guest House")
                Spacer()
                Button("Close", action: close)
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(minWidth: 360, idealWidth: 620, maxWidth: .infinity,
               minHeight: 280, idealHeight: 480, maxHeight: .infinity)
        .textSizeRoot()
    }
}
