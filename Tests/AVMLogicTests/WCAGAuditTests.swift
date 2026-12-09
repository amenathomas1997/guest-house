// WCAGAuditTests.swift
// Guest House — accessible virtual machines
//
// The WCAG audit of 2026-12-09: the parts of its fixes that are pure logic.

import AVFoundation
import XCTest
@testable import AVMLogic

final class WCAGAuditTests: XCTestCase {
    /// W9 (3.1.6): key names are written with hyphens and said with spaces,
    /// so VoiceOver with punctuation at All never says "dash" inside one.
    func testKeyNamesAreSaidWithSpaces() {
        XCTAssertEqual(Announcer.spokenForm("Press Control-Command-Escape to return to the Mac."),
                       "Press Control Command Escape to return to the Mac.")
        XCTAssertEqual(Announcer.spokenForm("Command-Option-Shift-A says it again; Command-F5 turns VoiceOver on."),
                       "Command Option Shift A says it again; Command F5 turns VoiceOver on.")
        XCTAssertEqual(Announcer.spokenForm("Control-Alt-Delete, or VO-Shift-M."), "Control Alt Delete, or VO Shift M.")
    }

    /// Other hyphens are words' own and stay.
    func testOtherHyphensStay() {
        for text in ["A sign-in screen and a Wi-Fi name.", "The built-in speakers, x86-64, 2026-12-09.",
                     "Shift-JIS? No: only a key after it counts, and Windows-only notices stay."] {
            XCTAssertEqual(Announcer.spokenForm(text), text == "Shift-JIS? No: only a key after it counts, and Windows-only notices stay."
                           ? "Shift JIS? No: only a key after it counts, and Windows only notices stay." : text)
        }
    }

    /// The line the list shows is one line of bounded length.
    func testTheShownLastMessageIsShort() {
        let long = String(repeating: "word ", count: 200)
        let shown = Announcer.shortened(long + "\nsecond line")
        XCTAssertFalse(shown.contains("\n"))
        XCTAssertLessThan(shown.count, 320)
        XCTAssertEqual(Announcer.shortened("Short."), "Short.")
    }

    /// F3: Stop Speaking gives back the failures the system voice had not
    /// begun, in order, and nothing else: not what is being said, not
    /// ordinary lines, not a failure already said.
    func testStopSpeakingKeepsFailuresNotYetBegun() {
        let lines = OwnVoiceLines()
        let voice = AVSpeechSynthesizer()
        let reading = AVSpeechUtterance(string: "A long reading")
        let said = AVSpeechUtterance(string: "A failure already said")
        let info = AVSpeechUtterance(string: "An ordinary line")
        let first = AVSpeechUtterance(string: "The backup failed")
        let second = AVSpeechUtterance(string: "The export failed")
        lines.add(said, text: "A failure already said", failure: true)
        lines.speechSynthesizer(voice, didStart: said)
        lines.speechSynthesizer(voice, didFinish: said)
        lines.add(reading, text: "A long reading", failure: true)
        lines.speechSynthesizer(voice, didStart: reading)
        lines.add(info, text: "An ordinary line", failure: false)
        lines.add(first, text: "The backup failed", failure: true)
        lines.add(second, text: "The export failed", failure: true)
        XCTAssertEqual(lines.takeFailuresNotBegun(), ["The backup failed", "The export failed"])
        XCTAssertEqual(lines.takeFailuresNotBegun(), [], "taken once")
    }
}
