// FieldHelp.swift
// Guest House — accessible virtual machines
//
// Shared pieces for what a person reads with their eyes in a sheet
// (2026-12-09, WCAG audit): explanatory text anyone can read (F1, F11), a
// control's rule shown under it and not only in its VoiceOver hint (F4),
// and a line that shows what was last said (F7, F2).

import AppKit
import SwiftUI

/// F11 (1.4.8): a paragraph is at most about 80 characters wide, with more
/// room between its lines. Both follow Guest House's text size (TextSize),
/// so a larger size doesn't make the lines shorter in characters.
private struct ReadableWidth: ViewModifier {
    @AppStorage(TextSize.key) private var percent = 100
    /// The font's size in points at 100 percent.
    let points: CGFloat

    func body(content: Content) -> some View {
        let scale = CGFloat(max(100, percent)) / 100
        content
            .lineSpacing(points * 0.25 * scale)
            .fixedSize(horizontal: false, vertical: true)
            // About 0.46 of the font's size for each character.
            .frame(maxWidth: points * 37 * scale, alignment: .leading)
    }
}

extension View {
    /// The text that explains a setting. F1 (1.4.3, 1.4.6): callout size in
    /// the primary colour; it was caption size in grey, 3.8:1 in light mode.
    func explanation() -> some View {
        self.font(TextSize.font(.callout)).modifier(ReadableWidth(points: 12))
    }

    /// A paragraph in the body font, with the same width and line spacing.
    func readableParagraph() -> some View {
        modifier(ReadableWidth(points: 13))
    }

    /// F4 (3.3.2, 3.3.5): a hint VoiceOver reads, and the same words as the
    /// control's help tag for everyone else. One text, so VoiceOver has it
    /// once.
    func hintAndHelp(_ text: String) -> some View {
        accessibilityHint(text).help(text)
    }

    /// F14 (1.3.5): a person's name. macOS has this content type from 14.
    @ViewBuilder
    func personNameContentType() -> some View {
        if #available(macOS 14.0, *) {
            textContentType(.name)
        } else {
            self
        }
    }
}

/// W4 (3.3.3): an error's own words as a sentence, then what to do next,
/// unless the error's words already say that. For "Reason: …" in a message.
func reasonSentence(_ error: Error, next: String? = nil) -> String {
    var words = error.localizedDescription
    if !(words.hasSuffix(".") || words.hasSuffix("!") || words.hasSuffix("?")) { words += "." }
    guard let next, !words.contains("Next:") else { return words }
    return "\(words) Next: \(next)"
}

/// F4: a rule, a limit or a consequence, shown under its control. Give the
/// control a hint that says the same words: this text is hidden from
/// VoiceOver, so it isn't read twice.
struct FieldRule: View {
    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .explanation()
            .accessibilityHidden(true)
    }
}

/// F7 (4.1.3, 3.3.1): what a sheet last said, as text that stays, so it can
/// be read by eye, in braille, or again with VoiceOver. It is spoken once,
/// by Announcer: changing this text says nothing by itself, and it must not
/// be given the updatesFrequently trait or a layout-changed notification.
/// F2 (1.4.3): the words are in the primary colour; an error is marked by
/// the word "Error" and a symbol, never by colour alone.
struct StatusLine: View {
    struct Message {
        enum Kind { case info, success, failure }
        var text: String
        var kind: Kind

        init(_ text: String, _ tone: Announcer.Tone) {
            self.text = text
            switch tone {
            case .success: kind = .success
            case .failure: kind = .failure
            default: kind = .info
            }
        }

        /// As shown: a failure starts with the word.
        var shown: String { kind == .failure ? "Error: \(text)" : text }
    }

    let message: Message

    init(_ message: Message) { self.message = message }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            switch message.kind {
            case .failure:
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
            case .success:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)
            case .info:
                EmptyView()
            }
            Text(message.shown)
                .readableParagraph()
                .accessibilityLabel("Status: \(message.shown)")
        }
    }
}

/// F20 (3.3.1, 3.3.6): a new password asked twice in an alert, with Show
/// the password, and checked before the alert closes. The alert stays open
/// while the two differ, with the problem shown under the fields and said.
///
///     let fields = PasswordPairFields(label: "Password for …")
///     alert.accessoryView = fields.view
///     fields.guardButton(alert.buttons[1], returning: .alertSecondButtonReturn)
///     alert.layout()
///     fields.joinKeyLoop(with: alert.buttons)
final class PasswordPairFields: NSObject {
    let view: NSView
    private let secure = NSSecureTextField()
    private let secureAgain = NSSecureTextField()
    private let plain = NSTextField()
    private let plainAgain = NSTextField()
    private let show: NSButton
    private let problem = NSTextField(wrappingLabelWithString: "")
    private var code = NSApplication.ModalResponse.alertSecondButtonReturn
    /// The alert's buttons, which Tab goes on to after the checkbox
    /// (joinKeyLoop). Empty until then: the loop is the fields and the
    /// checkbox alone.
    private var loopButtons: [NSButton] = []

    /// The field to start in.
    var firstField: NSView { secure }

    var password: String { show.state == .on ? plain.stringValue : secure.stringValue }
    private var again: String { show.state == .on ? plainAgain.stringValue : secureAgain.stringValue }
    var matches: Bool { password == again }

    init(label: String) {
        // Sized for Guest House's text size, as the alert's own text is.
        let scale = TextSize.scale
        let width = min(480, (300 * scale).rounded())
        let fieldHeight = (24 * scale).rounded()
        let checkHeight = (20 * scale).rounded()
        // Room for the problem from the start: an alert doesn't grow once
        // it's open.
        let problemHeight = (36 * scale).rounded()
        let gap: CGFloat = 6
        let checkY = problemHeight + gap
        let againY = checkY + checkHeight + gap
        let firstY = againY + fieldHeight + gap
        view = NSView(frame: NSRect(x: 0, y: 0, width: width, height: firstY + fieldHeight))
        show = NSButton(checkboxWithTitle: "Show the password", target: nil, action: nil)
        super.init()

        let font = TextSize.nsFont()
        let rows: [(NSTextField, CGFloat, String, String)] = [
            (secure, firstY, "Password", label),
            (plain, firstY, "Password", "\(label), shown"),
            (secureAgain, againY, "Password again", "The password again, to check it"),
            (plainAgain, againY, "Password again", "The password again, to check it, shown"),
        ]
        for (field, y, placeholder, name) in rows {
            field.frame = NSRect(x: 0, y: y, width: width, height: fieldHeight)
            field.font = font
            field.placeholderString = placeholder
            field.setAccessibilityLabel(name)
        }
        plain.isHidden = true
        plainAgain.isHidden = true
        show.frame = NSRect(x: 0, y: checkY, width: width, height: checkHeight)
        show.font = font
        show.target = self
        show.action = #selector(showChanged(_:))
        problem.frame = NSRect(x: 0, y: 0, width: width, height: problemHeight)
        problem.font = font
        problem.textColor = .labelColor
        problem.isHidden = true
        // In reading order: the first password (hidden or shown), the
        // second, the checkbox, the problem.
        for part in [secure, plain, secureAgain, plainAgain, show, problem] as [NSView] {
            view.addSubview(part)
        }
        chainKeyViews()
    }

    /// Tab goes from the first password to the second, to Show the
    /// password, through the alert's buttons from left to right, and back
    /// to the first password; Shift-Tab the other way. Call it once the
    /// alert has its buttons and has been laid out (`alert.layout()`).
    ///
    /// 2026-12-09, review of the tenth audit's fixes: only the two hidden
    /// fields were joined, and the two shown ones. An alert given a first
    /// field of its own (initialFirstResponder) is not given a key loop by
    /// AppKit, so with the keyboard alone (Full Keyboard Access) Tab never
    /// reached Show the password or the buttons, and stopped at the second
    /// field.
    func joinKeyLoop(with buttons: [NSButton]) {
        loopButtons = buttons
        chainKeyViews()
    }

    /// The loop through whichever pair of fields is showing. Made again
    /// each time the checkbox swaps them: the pair that is hidden is left
    /// out, not stepped over.
    private func chainKeyViews() {
        let shown = show.state == .on
        // An alert's first button is the one furthest right.
        let first: NSView = shown ? plain : secure
        let second: NSView = shown ? plainAgain : secureAgain
        var order: [NSView] = [first, second, show]
        for button in loopButtons.reversed() { order.append(button) }
        for (index, view) in order.enumerated() {
            view.nextKeyView = order[(index + 1) % order.count]
        }
    }

    /// `button` closes the alert only when the two passwords are the same.
    func guardButton(_ button: NSButton, returning code: NSApplication.ModalResponse) {
        self.code = code
        button.target = self
        button.action = #selector(confirm(_:))
    }

    @objc private func showChanged(_ sender: NSButton) {
        let shown = sender.state == .on
        // The field being typed in, if any: typing must carry on in the one
        // that takes its place, not in a hidden field.
        let editing = (view.window?.firstResponder as? NSTextView)?.delegate as? NSTextField
        let swaps: [(from: NSTextField, to: NSTextField)] = shown
            ? [(secure, plain), (secureAgain, plainAgain)]
            : [(plain, secure), (plainAgain, secureAgain)]
        for swap in swaps {
            swap.to.stringValue = swap.from.stringValue
            swap.from.isHidden = true
            swap.to.isHidden = false
        }
        // The loop follows the pair now showing (2026-12-09, review of the
        // tenth audit's fixes).
        chainKeyViews()
        if let editing, let swap = swaps.first(where: { $0.from === editing }) {
            view.window?.makeFirstResponder(swap.to)
        }
    }

    @objc private func confirm(_ sender: NSButton) {
        if matches {
            NSApp.stopModal(withCode: code)
            return
        }
        problem.stringValue = "Error: The two passwords aren't the same. Type both again."
        problem.isHidden = false
        Announcer.shared.announce("The two passwords aren't the same. Type both again, then choose \(sender.title).", tone: .failure)
    }
}
