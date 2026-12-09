// HelpGuide.swift
// Guest House — accessible virtual machines
//
// The guide from the Help menu (2026-12-09, WCAG audit W14, criteria 3.2.6
// Consistent Help and 3.3.5 Help). Help had only "Guest House README on
// GitHub": a web page, which needs the internet and leaves the app, and the
// README is not the user's guide. Help, Guest House Guide opens the guide:
//
//   - in a window of Guest House's own, when the guide is inside the app
//     (a file named AVM-TESTER-GUIDE.md in Resources). Its headings are
//     headings and each paragraph is a row, so VoiceOver and a braille
//     display read it piece by piece and VO-Command-H moves by heading.
//   - on the web otherwise, saying so first. The build copies the guide
//     into the app (the staging Run Script phase), so this is only for a
//     copy of the app that has lost the file.

import AppKit
import SwiftUI

struct GuideBlock: Identifiable {
    enum Kind { case heading(Int), paragraph, listItem }
    let id: Int
    let kind: Kind
    let text: String
}

@MainActor
enum HelpGuide {
    static let fileName = "AVM-TESTER-GUIDE"
    static let webAddress = "https://github.com/amenathomas1997/guest-house/blob/main/AVM-TESTER-GUIDE.md"

    private static var window: NSWindow?

    static var bundledGuide: URL? {
        Bundle.main.url(forResource: fileName, withExtension: "md")
    }

    static func open() {
        guard let file = bundledGuide, let text = try? String(contentsOf: file, encoding: .utf8) else {
            AVMLog.write("Guest House: Help menu — the guide is not inside the app; opening it on the web.")
            Announcer.shared.announce("The guide opens in your web browser, so it needs the internet. The Tour and Words Guest House Uses, in the Help menu, work without it.", tone: .info)
            // After the line (review of the fixes): VoiceOver reads these
            // only from the app in front, and the browser took the front in
            // the same moment, so the line was cut off.
            Task { @MainActor in
                let deadline = Date().addingTimeInterval(6)
                try? await Task.sleep(for: .milliseconds(400))
                while Announcer.shared.isSpeaking, Date() < deadline {
                    try? await Task.sleep(for: .milliseconds(200))
                }
                if let url = URL(string: webAddress) { NSWorkspace.shared.open(url) }
            }
            return
        }
        if window == nil {
            let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 620),
                                 styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                 backing: .buffered, defer: false)
            panel.title = "Guest House Guide"
            panel.isReleasedWhenClosed = false
            panel.contentMinSize = NSSize(width: 360, height: 300)
            panel.contentView = NSHostingView(rootView: GuideView(blocks: blocks(from: text)) { window?.close() })
            panel.center()
            window = panel
        }
        AVMLog.write("Guest House: Help menu — the guide shown in Guest House's own window")
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// The guide's Markdown as headings, paragraphs and list items, with
    /// the marks a reader should not have to hear taken out.
    static func blocks(from markdown: String) -> [GuideBlock] {
        var blocks: [GuideBlock] = []
        var kind: GuideBlock.Kind?
        var words: [String] = []
        var inComment = false
        var inCode = false

        func finish() {
            if let kind, !words.isEmpty {
                blocks.append(GuideBlock(id: blocks.count, kind: kind, text: plain(words.joined(separator: " "))))
            }
            kind = nil
            words = []
        }

        for raw in markdown.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            // Comments for the people who build Guest House, not its readers.
            if inComment {
                if line.contains("-->") { inComment = false }
                continue
            }
            if line.hasPrefix("<!--") {
                if !line.contains("-->") { inComment = true }
                continue
            }
            if line.hasPrefix("```") {
                finish()
                inCode.toggle()
                continue
            }
            if inCode {
                // A line of something to type: its own row, as written.
                if !line.isEmpty { blocks.append(GuideBlock(id: blocks.count, kind: .paragraph, text: line)) }
                continue
            }
            if line.isEmpty || line == "---" {
                finish()
                continue
            }
            if line.hasPrefix("#") {
                finish()
                let level = line.prefix { $0 == "#" }.count
                let title = plain(String(line.dropFirst(level)).trimmingCharacters(in: .whitespaces))
                if !title.isEmpty { blocks.append(GuideBlock(id: blocks.count, kind: .heading(min(level, 6)), text: title)) }
                continue
            }
            if let item = listItemText(line) {
                finish()
                kind = .listItem
                words = [item]
                continue
            }
            if kind == nil { kind = .paragraph }
            words.append(line.hasPrefix("> ") ? String(line.dropFirst(2)) : line)
        }
        finish()
        return blocks
    }

    /// "- text", "* text" or "12. text": the text; nil for any other line.
    private static func listItemText(_ line: String) -> String? {
        if line.hasPrefix("- ") || line.hasPrefix("* ") { return String(line.dropFirst(2)) }
        let digits = line.prefix { $0.isNumber }
        if !digits.isEmpty, digits.count < 4, line.dropFirst(digits.count).hasPrefix(". ") {
            return String(line)
        }
        return nil
    }

    /// Without Markdown's own marks: bold stars, code ticks, and a link as
    /// its words followed by its address.
    private static func plain(_ text: String) -> String {
        var result = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
        if let links = try? NSRegularExpression(pattern: "\\[([^\\]]+)\\]\\(([^)]+)\\)") {
            result = links.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result),
                                                    withTemplate: "$1 ($2)")
        }
        return result
    }
}

struct GuideView: View {
    let blocks: [GuideBlock]
    let close: () -> Void
    @State private var selection: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            List(blocks, selection: $selection) { block in
                row(block)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .listStyle(.inset)
            .accessibilityLabel("Guest House Guide")
            HStack {
                Text("The Up and Down Arrow keys move through the guide. With VoiceOver, VO-Command-H moves to the next heading.")
                    .font(TextSize.font(.callout))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button("Close", action: close)
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(minWidth: 360, idealWidth: 680, maxWidth: .infinity,
               minHeight: 300, idealHeight: 620, maxHeight: .infinity)
        .textSizeRoot()
    }

    @ViewBuilder
    private func row(_ block: GuideBlock) -> some View {
        switch block.kind {
        case .heading(let level):
            Text(block.text)
                .font(TextSize.font(level == 1 ? .title : level == 2 ? .title2 : .headline))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(Self.heading(level))
        case .paragraph:
            Text(block.text)
                .font(TextSize.font(.body))
                .fixedSize(horizontal: false, vertical: true)
        case .listItem:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").font(TextSize.font(.body)).accessibilityHidden(true)
                Text(block.text)
                    .font(TextSize.font(.body))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private static func heading(_ level: Int) -> AccessibilityHeadingLevel {
        switch level {
        case 1: return .h1
        case 2: return .h2
        case 3: return .h3
        case 4: return .h4
        case 5: return .h5
        default: return .h6
        }
    }
}
