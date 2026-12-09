//
//  Announcer.swift
//  Guest House
//
//  Created by Allison Meloy on 7/12/26.
//


// Announcer.swift
// Guest House — accessible virtual machines
//
// Interrupting, non-visual announcements for events the user must not miss
// (pipeline failure/completion, unexpected VM death). Motivated by the
// 2026-07-11 wrong-ISO incident: the pipeline's validation gate failed in
// under a second with exactly the right message — but nothing ANNOUNCED it,
// and half an hour passed before the failure was discovered by reading the
// debug log. A sighted user would have glanced and seen it; announcements are
// the non-visual glance.
//
// DESIGN — sound + synthesized speech, both unconditional:
//   - Sound first (NSSound): Glass for success, Basso for failure, Tink for
//     neutral state changes — the verdict reaches the ears before the speech
//     does, and works even if speech is interrupted or missed.
//   - Then the SYSTEM VOICE speaks the message via AVSpeechSynthesizer —
//     deliberately the same mechanism as the Terminal `alert`/`say` pattern
//     that is already the proven background-completion channel in this
//     project's workflow. Speech synthesis needs NO permission, plays
//     regardless of which app is frontmost, and is independent of VoiceOver.
//
// INTERRUPTION POLICY (revised 2026-07-24 — the eaten-announcement bug):
//   Originally EVERY announcement stopped any speech in progress. On the
//   first healthy-speed install, "Install media ready. Starting the virtual
//   machine." (pipeline success) was dispatched one second before auto-lock's
//   "Windows keyboard on" — the second announcement silenced the first
//   before it was heard. An 8-second pipeline makes this collision the NORM,
//   not a race. Policy now:
//     - .failure INTERRUPTS: stops current speech AND flushes any queued
//       utterances (stale success messages after a failure would mislead).
//       Failures keep their absolute right-of-way.
//     - .success and .info ENQUEUE: AVSpeechSynthesizer's native utterance
//       queue speaks them in order, nothing is lost. Sounds still play
//       immediately for every tone — the audible verdict stays real-time
//       even when its speech is waiting in line.
//
// REVISED 2026-10-18 (Allison): Guest House speech should never interrupt other
//   speech if it can be helped. Failures now ENQUEUE too, and nothing is
//   flushed. The failure sound still plays the instant it happens, so the
//   verdict stays real-time. Lines are spoken in the order they happened,
//   so an older success line before a failure is history, not a claim.
//   USB sends speak at most one failure line per device, so failures no
//   longer pile up in the queue.
//
// Considered and REJECTED: UNUserNotificationCenter banners (requires a
// one-time permission grant, adds a notarization/entitlement variable) and
// NSAccessibility announcements (VoiceOver only speaks them from the FOCUSED
// app, so they cannot interrupt when Guest House is in the background — the exact
// case that motivated this file).
//
// KNOWN TRADEOFFS (accepted): the system voice does not coordinate with
// VoiceOver — for rare, must-not-miss events, talking over VO is the point.
// Speech is ephemeral — the console/debug log remains the durable record.
//
// VOICEOVER FIRST (2026-10-28, the user's request: "as much as possible
// voiced by VoiceOver rather than the system voice"). With VoiceOver on:
//   - Guest House in front: an accessibility announcement, which VoiceOver reads in
//     the user's own voice and rate, after what it's saying (medium
//     priority, keeping Allison's never-interrupt rule).
//   - Guest House not in front, where VoiceOver doesn't read another app's
//     announcements: VoiceOver's own "output" command through AppleScript,
//     which it reads whatever app is in front. That needs VoiceOver
//     Utility's "Allow VoiceOver to be controlled with AppleScript"; until
//     it's on, those lines use the system voice, and Guest House says once how to
//     turn it on.
// The system voice stays for VoiceOver off (a macOS machine has it, say)
// and for any line VoiceOver couldn't be given. The sounds are unchanged.
//
// TEXT AS WELL AS SPEECH (2026-12-09, WCAG 2.2 audit). "Speech is ephemeral"
// above was the failure: a line said by the system voice reached no braille
// display and could not be heard again. Now every line is also kept as text
// (the last 100, in memory) for the Recent Messages window, the Virtual
// Machines list and Say Last Message Again. The same audit added: Stop
// Speaking; a volume for the system voice and a switch for the sounds; an
// English voice on a Mac whose language is not English; a short wait after
// the enter and leave sounds; and two ways to put lines off, `progress`
// and Hold notices that can wait until I ask. Each is described where it is.

import AppKit
import AVFoundation
// 2026-12-09, WCAG audit W1: for @Published; the recent messages are state
// a window and the list can show.
import Combine
import os

@MainActor
final class Announcer: ObservableObject {

    static let shared = Announcer()

    enum Tone {
        case success
        case failure
        /// Neutral state transition (e.g. focus lock on/off) — neither a
        /// verdict sound (Glass/Basso) nor silent: mode changes must be
        /// audible, but must not sound like an outcome.
        case info
        /// The keyboard going to a machine, and back to the Mac
        /// (2026-10-26): a rising and a falling pair of notes of Guest House's own,
        /// so where the keyboard is can be told apart from every other
        /// sound even while a screen reader talks over the words.
        case enterGuest
        case leaveGuest

        /// Distinct system sounds so the verdict is audible before the speech.
        var soundName: String? {
            switch self {
            case .success: return "Glass"
            case .failure: return "Basso"
            case .info:    return "Tink"
            case .enterGuest, .leaveGuest: return nil
            }
        }
    }

    /// The two-note sounds, made once: 90 ms per note, a fifth apart.
    private static let enterSound = twoNotes(from: 660, to: 990)
    private static let leaveSound = twoNotes(from: 990, to: 660)

    private static func twoNotes(from first: Double, to second: Double) -> NSSound? {
        let rate = 44_100.0
        let noteLength = Int(rate * 0.09)
        var samples = [Int16]()
        for frequency in [first, second] {
            for i in 0..<noteLength {
                let t = Double(i) / rate
                // A short fade in and out, so neither note clicks.
                let fade = min(1, Double(i) / 400, Double(noteLength - i) / 400)
                samples.append(Int16(sin(2 * .pi * frequency * t) * fade * 0.35 * Double(Int16.max)))
            }
        }
        var wav = Data()
        func put<T>(_ value: T) { withUnsafeBytes(of: value) { wav.append(contentsOf: $0) } }
        let dataSize = UInt32(samples.count * 2)
        wav.append(contentsOf: Array("RIFF".utf8)); put(UInt32(36 + dataSize).littleEndian)
        wav.append(contentsOf: Array("WAVEfmt ".utf8)); put(UInt32(16).littleEndian)
        put(UInt16(1).littleEndian); put(UInt16(1).littleEndian)          // PCM, mono
        put(UInt32(rate).littleEndian); put(UInt32(rate * 2).littleEndian)
        put(UInt16(2).littleEndian); put(UInt16(16).littleEndian)
        wav.append(contentsOf: Array("data".utf8)); put(dataSize.littleEndian)
        samples.forEach { put($0.littleEndian) }
        return NSSound(data: wav)
    }

    /// Retained for the lifetime of the app — AVSpeechSynthesizer stops
    /// speaking if it is deallocated mid-utterance.
    private let synthesizer = AVSpeechSynthesizer()
    /// The lines the system voice has been given and has not finished, so
    /// Stop Speaking can give back the failures it has not begun (F3).
    private let ownVoiceLines = OwnVoiceLines()

    private init() {}

    // MARK: Settings of its own (2026-12-09, WCAG audit F3 and F9)
    //
    // Each defaults to what Guest House did before the setting existed:
    // full volume, sounds on, progress spoken, nothing held until asked.

    /// F3 (1.4.2): how loud Guest House's own voice is, 10 to 100 percent.
    /// Only the system voice: VoiceOver's volume is VoiceOver's.
    nonisolated static let voiceVolumeKey = "AVMVoiceVolumePercent"
    /// F3 (1.4.2): the sounds that come with a message.
    nonisolated static let playSoundsKey = "AVMPlaySounds"
    /// F9 (2.2.4): progress said by itself. Off, it is said only when asked.
    nonisolated static let speakProgressKey = "AVMSpeakProgress"
    /// F9 (2.2.4, 3.2.5): notices that can wait are kept for Say Held Messages.
    nonisolated static let holdUntilAskedKey = "AVMHoldNoticesUntilAsked"

    nonisolated static var voiceVolume: Float {
        let stored = UserDefaults.standard.object(forKey: voiceVolumeKey) as? Double ?? 100
        return Float(min(100, max(10, stored)) / 100)
    }
    nonisolated static var playsSounds: Bool {
        UserDefaults.standard.object(forKey: playSoundsKey) as? Bool ?? true
    }
    nonisolated static var speaksProgress: Bool {
        UserDefaults.standard.object(forKey: speakProgressKey) as? Bool ?? true
    }
    nonisolated static var holdsUntilAsked: Bool {
        UserDefaults.standard.object(forKey: holdUntilAskedKey) as? Bool ?? false
    }

    // MARK: Recent messages (2026-12-09, WCAG audit W1 and F7: 4.1.3, 1.1.1)
    //
    // Every line Guest House says is also kept as text: a missed or
    // misheard line was gone, and with the system voice nothing reached a
    // braille display. The Recent Messages window (RecentMessages.swift)
    // lists them, the Virtual Machines list shows the newest, and Say Last
    // Message Again says it. In memory only, never in the log: a line read
    // off a machine's screen can hold a password (see `logAs`).

    /// What kind of line it was, in a word a list can show.
    nonisolated enum Kind: String, Sendable {
        case success = "Success"
        case failure = "Failure"
        case information = "Information"
    }

    nonisolated struct Message: Identifiable, Equatable, Sendable {
        nonisolated enum Delivery: Sendable {
            /// Said when it happened.
            case said
            /// Waiting: for the keyboard to come back, or to be asked for.
            case held
            /// Progress, with Speak progress automatically off.
            case notSaid
        }
        let id: Int
        let text: String
        let time: Date
        let kind: Kind
        var delivery: Delivery

        /// "10:42 AM", and the day too once it isn't today's.
        func timeWords(now: Date = Date()) -> String {
            Calendar.current.isDate(time, inSameDayAs: now)
                ? time.formatted(date: .omitted, time: .shortened)
                : time.formatted(date: .abbreviated, time: .shortened)
        }

        /// The time and the kind, in words: no colour or sound needed.
        func heading(now: Date = Date()) -> String {
            let waiting: String
            switch delivery {
            case .said: waiting = ""
            case .held: waiting = ", not said yet"
            case .notSaid: waiting = ", not spoken"
            }
            return "\(timeWords(now: now)), \(kind.rawValue)\(waiting)"
        }

        /// One line for VoiceOver, braille and the clipboard.
        func line(now: Date = Date()) -> String { "\(heading(now: now)): \(text)" }
    }

    nonisolated static let recentLimit = 100
    /// Oldest first; the window shows them newest first.
    @Published private(set) var recentMessages: [Message] = []
    /// The newest message, short enough for one place in a window.
    @Published private(set) var lastMessageText = ""
    /// The same with its time and kind before it.
    @Published private(set) var lastMessageLine = ""
    /// How many lines wait for Say Held Messages or the keyboard's return.
    @Published private(set) var heldCount = 0
    private var nextMessageID = 0

    /// One line of at most about 240 characters.
    nonisolated static func shortened(_ text: String) -> String {
        let flat = text.split(whereSeparator: \.isNewline).joined(separator: " ")
        guard flat.count > 240 else { return flat }
        let cut = flat.prefix(240)
        let end = cut.lastIndex(of: " ") ?? cut.endIndex
        return String(cut[..<end]) + "… The rest is in Recent Messages, in the Window menu."
    }

    @discardableResult
    private func remember(_ text: String, tone: Tone, delivery: Message.Delivery, shownAs: String? = nil) -> Int {
        nextMessageID += 1
        let kind: Kind
        switch tone {
        case .success: kind = .success
        case .failure: kind = .failure
        case .info, .enterGuest, .leaveGuest: kind = .information
        }
        let message = Message(id: nextMessageID, text: text, time: Date(), kind: kind, delivery: delivery)
        var all = recentMessages
        all.append(message)
        if all.count > Self.recentLimit { all.removeFirst(all.count - Self.recentLimit) }
        recentMessages = all
        // Text read off a machine's screen is named, not shown (review of
        // the fixes): the "Last message" line in the Virtual Machines list
        // kept a password or a document on show after the machine's own
        // screen had moved on. The words are in Recent Messages, which is
        // opened on purpose and gone when Guest House quits.
        lastMessageText = shownAs.map { "\($0). Its words are in Recent Messages, in the Window menu." } ?? Self.shortened(text)
        lastMessageLine = "\(message.heading()): \(lastMessageText)"
        return message.id
    }

    /// Lines that waited have now been said.
    private func markSaid(_ ids: [Int]) {
        guard !ids.isEmpty else { return }
        let said = Set(ids)
        recentMessages = recentMessages.map { message in
            guard said.contains(message.id) else { return message }
            var message = message
            message.delivery = .said
            return message
        }
    }

    /// Say Last Message Again (W2: 2.2.3, 2.2.4): a spoken line could not
    /// be heard a second time. Not put in the list again, and its words
    /// stay out of the log, as they did the first time when read off a screen.
    func sayLastMessageAgain() {
        guard let last = recentMessages.last else {
            AVMLog.write("Guest House: Say Last Message Again — nothing said yet")
            speak("Guest House has not said anything yet.")
            return
        }
        AVMLog.write("Guest House: Say Last Message Again — \(last.text.count) characters, first said at \(last.timeWords())")
        // A line still held is said now and no longer waits (review of the
        // fixes): it was said here and again on the return to the Mac.
        if let at = heldIDs.firstIndex(of: last.id) {
            held.remove(at: at)
            heldIDs.remove(at: at)
            heldCount = held.count
            markSaid([last.id])
        }
        speak(last.text)
    }

    /// Stop Speaking (F3, W3: 1.4.2): the system voice stops, and the lines
    /// waiting behind it are dropped, those waiting their turn with
    /// VoiceOver's AppleScript too. Their text stays in Recent Messages.
    /// What VoiceOver itself is saying stops with VoiceOver's Control key.
    func stopSpeaking() {
        stopCount.withLock { $0 += 1 }
        systemVoiceBusyUntil = .distantPast
        scriptBusyUntil = .distantPast
        voiceOverBusyUntil = .distantPast
        postNotBefore = .distantPast
        // A failure the system voice had not begun is said after all
        // (2026-12-09, WCAG audit F3, the part first left): with VoiceOver
        // off, stopping the voice emptied its whole queue, a failure
        // waiting behind a long reading with it. The line being said when
        // Stop Speaking was chosen stops, whatever it is: that is the one
        // the person chose to stop.
        let failures = ownVoiceLines.takeFailuresNotBegun()
        synthesizer.stopSpeaking(at: .immediate)
        for line in failures { ownVoice(line, keptThroughStop: true) }
        AVMLog.write("Guest House: Stop Speaking — the system voice is stopped and its waiting lines dropped\(failures.isEmpty ? "" : ", except \(failures.count) failure(s) not yet begun")")
    }

    /// One line to the system voice, kept track of until it has been said.
    private func ownVoice(_ message: String, lead: TimeInterval = 0, keptThroughStop: Bool = false) {
        if synthesizer.delegate == nil { synthesizer.delegate = ownVoiceLines }
        let line = utterance(message, lead: lead)
        ownVoiceLines.add(line, text: message, failure: keptThroughStop)
        synthesizer.speak(line)
    }

    /// F13 (3.1.1): every line for the system voice is made here. On a Mac
    /// whose language is not English the default voice read Guest House's
    /// English with another language's rules, so the line is given an
    /// English voice there; on an English Mac it keeps the voice the user
    /// chose, as before. F3: and its volume.
    private func utterance(_ text: String, lead: TimeInterval = 0) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        if let english = Self.englishVoiceIfNeeded { utterance.voice = english }
        utterance.volume = Self.voiceVolume
        if lead > 0 { utterance.preUtteranceDelay = lead }
        return utterance
    }

    /// The volume setting's Try It (F3): the system voice itself, whether
    /// or not VoiceOver is on, since it is that voice being set.
    func tryOwnVoice(_ message: String) {
        synthesizer.speak(utterance(message))
    }

    private static let englishVoiceIfNeeded: AVSpeechSynthesisVoice? =
        AVSpeechSynthesisVoice.currentLanguageCode().lowercased().hasPrefix("en")
            ? nil : AVSpeechSynthesisVoice(language: "en-US")

    /// A3: the two notes of the enter and leave sounds last 0.18 seconds;
    /// the words wait this long so their first one is clear of them.
    private static let toneLead: TimeInterval = 0.25

    /// Set by the jobs with no window, before they start: the
    /// accessibility audit, and building install media (2026-10-30).
    nonisolated(unsafe) static var isMuted = false

    /// True while the system voice is speaking or has lines waiting, or
    /// while VoiceOver is likely still reading Guest House's last line (its own
    /// queue can't be asked, so it's estimated from the line's length).
    /// USBPlugPrompt waits on this so a plug-in alert doesn't appear
    /// while "Mac keyboard on" is still being spoken.
    var isSpeaking: Bool { synthesizer.isSpeaking || Date() < voiceOverBusyUntil }

    /// The system voice, when VoiceOver isn't speaking for Guest House.
    func stopSystemVoice() { synthesizer.stopSpeaking(at: .immediate) }

    /// Lets what's being said finish, up to `seconds`, before Guest House exits
    /// (2026-10-26, code audit): the last outcomes of a quit ("…is saved",
    /// a USB device given back) were cut off as the process ended.
    func waitUntilQuiet(seconds: TimeInterval) {
        let deadline = Date().addingTimeInterval(seconds)
        // Lines still waiting to be handed to VoiceOver go first (fifth audit).
        let drained = DispatchSemaphore(value: 0)
        scriptQueue.async { drained.signal() }
        while drained.wait(timeout: .now()) == .timedOut && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        // VoiceOver's reading of the last line too (2026-10-28): a line
        // handed to it as Guest House quits was otherwise cut off with the window.
        while (synthesizer.isSpeaking || Date() < voiceOverBusyUntil) && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
    }

    // MARK: VoiceOver first (2026-10-28)

    private var voiceOverBusyUntil = Date.distantPast
    /// VoiceOver's AppleScript refused (not allowed in VoiceOver Utility, or
    /// Guest House not allowed to control it): background lines use the system
    /// voice for a minute, then VoiceOver is tried again (2026-10-30: a
    /// refusal held for the rest of the run, so a user who turned both
    /// switches on heard the system voice until Guest House quit).
    private var voiceOverScriptRefused: Bool { refusedLatch.withLock { Date() < $0 } }
    private var toldHowToAllowScripting = false
    private let scriptQueue = DispatchQueue(label: "avm.announcer.voiceover")

    /// Hands the line to VoiceOver. False when VoiceOver isn't on, or the
    /// line has to go to the system voice.
    private func speakWithVoiceOver(_ message: String, lead: TimeInterval = 0, survivesStop: Bool = false) -> Bool {
        // No app (2026-10-30): a command-line job, such as building install
        // media, has none, and with VoiceOver on, NSApp.isActive below
        // crashed it.
        guard NSApp != nil else { return false }
        // Stop Speaking since this line was asked for drops it (2026-12-09,
        // WCAG audit F3): read where the line is finally said.
        // A failure still waiting its turn is not dropped (review of the
        // fixes): Stop Speaking, chosen to end a long reading, took a
        // failure queued behind it, never heard and shown as said.
        let generation = survivesStop ? Self.keptThroughStop : stopCount.withLock { $0 }
        guard NSWorkspace.shared.isVoiceOverEnabled else {
            // VoiceOver just turned off with a scripted line still waiting
            // (2026-10-29, seventh audit): this one goes behind it, in order.
            if queuedScripts.withLock({ $0 }) > 0 {
                scriptQueue.async { self.systemVoiceInstead(message, generation: generation) }
                return true
            }
            return false
        }
        // `lead` (2026-12-09, WCAG audit A3): after the enter or leave sound.
        let start = max(Date(), voiceOverBusyUntil).addingTimeInterval(lead)
        // Ten seconds a line at most (2026-11-10, audit of that day #32):
        // a page read from a machine's screen booked two minutes, however
        // soon VoiceOver finished or was silenced, and every line from the
        // background waited out its share of that.
        voiceOverBusyUntil = start.addingTimeInterval(min(0.5 + Double(message.count) / 14, 10))
        if NSApp.isActive {
            let post = { self.postToVoiceOver(message) }
            // After a scripted line still waiting its turn (2026-10-29, sixth
            // audit): VoiceOver speaks a scripted line at once, so it cut off
            // a newer line said with Guest House in front, and the older line was
            // heard after it.
            // And after the system voice (seventh audit): with scripting
            // refused, a background line's system voice was talked over.
            // And after a line still waiting here (2026-12-09, WCAG audit
            // A3): one held back for its sound must not be passed by the
            // line said right after it.
            var notBefore = max(scriptBusyUntil, systemVoiceBusyUntil, postNotBefore)
            if lead > 0 { notBefore = max(notBefore, Date().addingTimeInterval(lead)) }
            let wait = notBefore.timeIntervalSinceNow
            if wait > 0 {
                postNotBefore = notBefore.addingTimeInterval(0.02)
                DispatchQueue.main.asyncAfter(deadline: .now() + min(wait, 20)) {
                    // Stop Speaking was chosen meanwhile (WCAG audit F3).
                    guard self.stillWanted(generation) else { return }
                    // Guest House left the front meanwhile (seventh audit): VoiceOver
                    // reads these only from the focused app, so the line was
                    // never heard.
                    // Through VoiceOver's script when it can be (review of
                    // the fixes): with the quarter second after the enter
                    // and leave sounds, every such line waits here, and one
                    // said as Guest House left the front went to the system
                    // voice, over VoiceOver and not in braille.
                    if NSApp.isActive { post() }
                    else if !self.speakWithVoiceOver(message, survivesStop: survivesStop) { self.systemVoiceInstead(message, generation: generation) }
                }
            } else {
                post()
            }
            return true
        }
        // Once refused, lines still go through the queue (sixth audit), so a
        // line said now isn't heard before one still waiting there.
        if voiceOverScriptRefused {
            systemVoiceBusyUntil = max(Date(), systemVoiceBusyUntil).addingTimeInterval(0.5 + Double(message.count) / 14)
            scriptQueue.async { self.systemVoiceInstead(message, generation: generation) }
            return true
        }
        scriptBusyUntil = voiceOverBusyUntil
        queuedScripts.withLock { $0 += 1 }
        // The line as an argument, never inside the script, after "--" (a
        // line starting with "-" read as an option to osascript). Each line
        // waits for the estimated end of the one before (2026-10-28, fifth
        // audit): VoiceOver speaks a scripted line at once, so two lines a
        // second apart cut each other off.
        // Only while VoiceOver runs, and never for long (sixth audit): a
        // line that waited while the user turned VoiceOver off launched it
        // again, and a VoiceOver that didn't answer held every line for the
        // two minutes AppleScript waits.
        scriptQueue.async {
            defer { self.queuedScripts.withLock { $0 -= 1 } }
            // Stop Speaking was chosen before its turn came (2026-12-09,
            // WCAG audit F3): dropped without waiting out its place.
            guard self.stillWanted(generation) else { return }
            let wait = start.timeIntervalSinceNow
            if wait > 0 { Thread.sleep(forTimeInterval: min(wait, 20)) }
            // Stop Speaking was chosen while it waited (WCAG audit F3).
            guard self.stillWanted(generation) else { return }
            if self.refusedLatch.withLock({ Date() < $0 }) {
                self.systemVoiceInstead(message, generation: generation)
                return
            }
            let script = Process()
            script.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            // The line as text before the tell (2026-10-30, a tester's log):
            // "output (item 1 of argv)" sent VoiceOver a reference to the
            // item, and it answered "item 1 of {...} doesn't understand the
            // output message" (-1708), on every line.
            script.arguments = ["-e", "on run argv",
                                "-e", "if application \"VoiceOver\" is not running then return \"off\"",
                                "-e", "set spoken to (item 1 of argv) as text",
                                "-e", "with timeout of 5 seconds",
                                "-e", "tell application \"VoiceOver\" to output spoken",
                                "-e", "end timeout",
                                "-e", "return \"said\"",
                                "-e", "end run", "--", message]
            let output = Pipe()
            script.standardOutput = output
            let errors = Pipe()
            script.standardError = errors
            guard (try? script.run()) != nil else {
                self.scriptFailed(message, error: "osascript couldn't be run", refused: false, generation: generation)
                return
            }
            let printed = output.fileHandleForReading.readDataToEndOfFile()
            let said = errors.fileHandleForReading.readDataToEndOfFile()
            script.waitUntilExit()
            if script.terminationStatus == 0 {
                if String(decoding: printed, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines) == "off" {
                    self.systemVoiceInstead(message, generation: generation)
                }
                return
            }
            let error = String(decoding: said, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            // A refusal, for a minute: Guest House isn't allowed to control
            // VoiceOver (-1743), or VoiceOver's scripting is off (-10000,
            // "AppleEvent handler failed", in a tester's log with the
            // switch off; -10004). Not -1708 (2026-10-30): that was this
            // script's own mistake, above. Anything else (VoiceOver
            // restarting, a timeout) is this line only (fifth audit).
            let refused = ["-1743", "-10000", "-10004"].contains { error.contains($0) }
            if refused { self.refusedLatch.withLock { $0 = Date().addingTimeInterval(60) } }
            self.scriptFailed(message, error: error, refused: refused, generation: generation)
        }
        return true
    }

    /// An accessibility announcement: VoiceOver's own voice, and its braille
    /// display. VoiceOver takes these only from the app in front.
    private func postToVoiceOver(_ message: String) {
        let element: Any = NSApp.keyWindow ?? NSApp.mainWindow ?? NSApp as Any
        NSAccessibility.post(element: element, notification: .announcementRequested, userInfo: [
            .announcement: message,
            .priority: NSAccessibilityPriorityLevel.medium.rawValue,
        ])
    }

    /// A line VoiceOver's AppleScript did not take. The system voice says
    /// it, unless VoiceOver is on and Guest House has come to the front
    /// since: then it goes as an announcement, which reaches VoiceOver's
    /// braille display, and the system voice stays quiet so it is not heard
    /// twice (2026-12-09, WCAG audit W1). With Guest House behind another
    /// app an announcement reaches nothing (see the header), so there the
    /// text is in Recent Messages only. Not while the system voice is
    /// talking: the two would overlap, and the order would be lost.
    private func sayWithoutScript(_ message: String, keptThroughStop: Bool = false) {
        if NSApp != nil, NSWorkspace.shared.isVoiceOverEnabled, NSApp.isActive, !synthesizer.isSpeaking {
            postToVoiceOver(message)
        } else {
            ownVoice(message, keptThroughStop: keptThroughStop)
        }
    }

    /// When the last scripted line is expected to have been said.
    private var scriptBusyUntil = Date.distantPast
    /// When the system voice, standing in for a refused script, is expected
    /// to have finished (seventh audit).
    private var systemVoiceBusyUntil = Date.distantPast
    /// The earliest the next announcement may go to VoiceOver from the
    /// front: after one still waiting its turn (2026-12-09, WCAG audit A3).
    private var postNotBefore = Date.distantPast
    /// How many times Stop Speaking was chosen, readable from the script
    /// queue: a line asked for before the last one is dropped (WCAG audit F3).
    private nonisolated let stopCount = OSAllocatedUnfairLock(initialState: 0)
    /// Scripted lines queued and not yet handed over (seventh audit).
    private nonisolated let queuedScripts = OSAllocatedUnfairLock(initialState: 0)
    /// Until when a refusal holds, readable from the script queue (sixth
    /// audit).
    private nonisolated let refusedLatch = OSAllocatedUnfairLock(initialState: Date.distantPast)

    /// VoiceOver control found allowed (the Permissions window's check):
    /// the next background line goes to VoiceOver again.
    nonisolated func voiceOverControlAllowed() {
        refusedLatch.withLock { $0 = .distantPast }
    }

    private nonisolated func scriptFailed(_ message: String, error: String, refused: Bool, generation: Int) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                AVMLog.write("Guest House: Announcer — VoiceOver's AppleScript failed (\(error)); \(refused ? "lines said while Guest House isn't in front use the system voice" : "this line uses the system voice").")
                // Stop Speaking was chosen meanwhile (2026-12-09, WCAG audit F3).
                guard self.stillWanted(generation) else { return }
                self.sayWithoutScript(message, keptThroughStop: generation == Self.keptThroughStop)
                if refused, !self.toldHowToAllowScripting {
                    self.toldHowToAllowScripting = true
                    // In Recent Messages too (WCAG audit W1): this was the
                    // one line said with no text kept anywhere.
                    let how = "To hear Guest House in VoiceOver while you're in other apps, open VoiceOver Utility, and in General, turn on Allow VoiceOver to be controlled with AppleScript; and in System Settings, Privacy and Security, Automation, allow Guest House to control VoiceOver."
                    self.remember(how, tone: .info, delivery: .said)
                    self.sayWithoutScript(how)
                }
            }
        }
    }

    /// The generation of a line Stop Speaking leaves alone.
    private nonisolated static let keptThroughStop = -1
    private nonisolated func stillWanted(_ generation: Int) -> Bool {
        generation == Self.keptThroughStop || generation == stopCount.withLock { $0 }
    }

    /// The system voice for this line, in its turn.
    private nonisolated func systemVoiceInstead(_ message: String, generation: Int) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                // Stop Speaking was chosen meanwhile (2026-12-09, WCAG audit F3).
                guard self.stillWanted(generation) else { return }
                self.sayWithoutScript(message, keptThroughStop: generation == Self.keptThroughStop)
            }
        }
    }

    // MARK: Not over the machine's screen reader (2026-10-31)
    //
    // With the keyboard in a machine whose own screen reader is talking,
    // VoiceOver reading Guest House's updates talks over it, both in one pair of
    // headphones or one hearing aid. So lines marked routine wait, and are
    // said when the keyboard comes back to the Mac. While no screen reader
    // runs in the machine (Setup, a restart), nothing waits: Guest House is the only
    // voice then.
    //
    // Opt-in (2026-11-01, audit): this first held every .info line, about 200
    // of them, and caught the spoken quit question, "another window took the
    // keyboard", disk-nearly-full warnings and answers to what the user had
    // just asked. Only callers that mean routine say so.

    /// The machine the keyboard is in (FocusLockManager), or nil.
    nonisolated(unsafe) static var keyboardIn: String?
    /// That machine's id (2026-11-10, audit of that day #8): the hold went
    /// by name, GuestWatch kept the name from Start, and a rename while
    /// running left Guest House talking over the machine's screen reader.
    nonisolated(unsafe) static var keyboardInID: String?
    /// The machines whose screen reader is running now (GuestWatch), by id.
    nonisolated(unsafe) static var readerRunningIn: Set<String> = []
    private var held: [String] = []
    /// The same lines in Recent Messages, to mark them said.
    private var heldIDs: [Int] = []
    private var heldIn: String?

    /// Whether a line waits until the keyboard is back on the Mac.
    nonisolated static func holds(routine: Bool, keyboardIn machine: String?, readerRunningIn running: Set<String>, settingOn: Bool) -> Bool {
        guard routine, settingOn, let machine else { return false }
        return running.contains(machine)
    }

    private static var holdSettingOn: Bool {
        UserDefaults.standard.object(forKey: GuestWatchSettings.holdWhileInMachineKey) as? Bool ?? true
    }

    /// A routine line would wait now. Progress lines, stale by the time
    /// they'd be said, ask this and skip themselves.
    static var isHoldingRoutineLines: Bool {
        holds(routine: true, keyboardIn: keyboardInID, readerRunningIn: readerRunningIn, settingOn: holdSettingOn)
    }

    /// The Mac itself took the keyboard back (sleep, a locked screen), so
    /// the lines that waited stay until someone can hear them (2026-11-01,
    /// audit): FocusLockManager calls sayHeldLines when the Mac is back.
    nonisolated(unsafe) static var keepHeldLines = false

    func sayHeldLines() {
        Self.keepHeldLines = false
        // Held until asked for (2026-12-09, WCAG audit F9): coming back to
        // the Mac doesn't say them; Say Held Messages does.
        guard !Self.holdsUntilAsked, !held.isEmpty else { return }
        // Lines kept for asking, with that setting since turned off, have
        // no machine to name.
        guard let machine = heldIn, let summary = Self.heldSummary(held, machine: machine) else {
            sayHeldMessages()
            return
        }
        // Where the earlier ones are (WCAG audit W2): "And 2 earlier." left
        // them in the log only.
        let more = held.count > 5 ? " They are in Recent Messages, in the Window menu." : ""
        markSaid(heldIDs)
        held = []; heldIDs = []; heldIn = nil; heldCount = 0
        AVMLog.write("Guest House: said the \(summary.count) characters that waited")
        speak(summary + more)
    }

    /// Say Held Messages (2026-12-09, WCAG audit F9: 2.2.4, 3.2.5): what
    /// waited, now, wherever the keyboard is; the user asked.
    func sayHeldMessages() {
        let lines = held
        markSaid(heldIDs)
        held = []; heldIDs = []; heldIn = nil; heldCount = 0
        AVMLog.write("Guest House: Say Held Messages — \(lines.count) line(s) had waited")
        speak(Self.heldSummaryOnRequest(lines))
    }

    /// What Say Held Messages says: the newest few, in order.
    nonisolated static func heldSummaryOnRequest(_ lines: [String]) -> String {
        guard !lines.isEmpty else { return "No messages are waiting." }
        guard lines.count > 1 else { return "One message waited: \(lines[0])" }
        let kept = lines.suffix(5)
        let more = lines.count - kept.count
        guard more > 0 else { return "\(lines.count) messages waited: " + kept.joined(separator: " ") }
        return "\(lines.count) messages waited. The newest \(kept.count): " + kept.joined(separator: " ")
            + " The \(more) before \(more == 1 ? "is" : "are") in Recent Messages, in the Window menu."
    }

    /// What's said for the lines that waited: the newest few, in order.
    nonisolated static func heldSummary(_ lines: [String], machine: String) -> String? {
        guard !lines.isEmpty else { return nil }
        let kept = lines.suffix(5)
        let more = lines.count - kept.count
        return "While you were in \(machine): " + kept.joined(separator: " ") + (more > 0 ? " And \(more) earlier." : "")
    }

    /// Play the tone's sound immediately, then speak the message with the
    /// system voice. Every tone enqueues behind whatever is speaking, so
    /// nothing is cut off or silently eaten. See INTERRUPTION POLICY in
    /// the header (revised 2026-10-18).
    ///
    /// `routine`: it may wait while a machine's screen reader talks, or,
    /// with Hold notices that can wait until I ask, until Say Held Messages.
    /// Only for a notice that needs nothing from the user: a failure is
    /// never held, whatever the caller says (2026-12-09, WCAG audit F9).
    /// `progress`: how far something has got, said by itself. With Speak
    /// progress automatically off it is kept as text and not spoken (F9).
    /// `logAs`: what the log says instead of the words, for text read off a
    /// machine's screen (2026-11-01, audit: a password or document shown
    /// there reached the log that Report a Problem sends).
    func announce(_ message: String, tone: Tone, routine: Bool = false, progress: Bool = false, logAs: String? = nil) {
        // The accessibility audit (AccessibilityAudit.swift, 2026-10-26)
        // opens Guest House's screens with no one at them; their announcements are
        // kept quiet so it never talks over the user's own VoiceOver.
        guard !Self.isMuted else { return }
        let canWait = tone != .failure
        if progress, canWait, !Self.speaksProgress {
            AVMLog.write("Guest House: not said, Speak progress automatically is off (\(tone)) — \(logAs ?? message)")
            remember(message, tone: tone, delivery: .notSaid, shownAs: logAs)
            return
        }
        if routine, canWait, Self.holdsUntilAsked {
            AVMLog.write("Guest House: held until asked for (\(tone)) — \(logAs ?? message)")
            held.append(message)
            heldIDs.append(remember(message, tone: tone, delivery: .held, shownAs: logAs))
            heldCount = held.count
            return
        }
        // In the log as well (2026-10-26, code audit): the log's header
        // promises spoken announcements, and a failure said without its own
        // log line was missing from every diagnostic report.
        if routine, canWait, Self.isHoldingRoutineLines {
            AVMLog.write("Guest House: held while in \(Self.keyboardIn ?? "?") (\(tone)) — \(logAs ?? message)")
            held.append(message)
            heldIDs.append(remember(message, tone: tone, delivery: .held, shownAs: logAs))
            heldIn = Self.keyboardIn
            heldCount = held.count
            return
        }
        AVMLog.write("Guest House: said (\(tone)) — \(logAs ?? message)")
        remember(message, tone: tone, delivery: .said, shownAs: logAs)
        // 2026-12-09, WCAG audit F3 (1.4.2): the sounds can be turned off.
        var lead: TimeInterval = 0
        if Self.playsSounds {
            switch tone {
            case .enterGuest: Self.play(Self.enterSound); lead = Self.toneLead
            case .leaveGuest: Self.play(Self.leaveSound); lead = Self.toneLead
            default: Self.play(tone.soundName.flatMap { NSSound(named: $0) })
            }
        }

        speak(message, lead: lead, survivesStop: tone == .failure)
        // Back on the Mac: what waited.
        if case .leaveGuest = tone, !Self.keepHeldLines { sayHeldLines() }
    }

    /// A tone, never on the main thread (2026-12-09, found in the tenth
    /// audit's live round): with the Mac's sound output not answering, a
    /// wireless headset off and its receiver still in, the failure tone of
    /// "the sound output isn't answering" waited on that same output, and
    /// Guest House with it, for 24 minutes. One at a time: while a tone is
    /// still stuck there, later ones are left out and no more threads are
    /// spent on it. The words don't wait for it.
    private nonisolated static let toneQueue = DispatchQueue(label: "avm.announcer.tones")
    private nonisolated static let toneLock = NSLock()
    /// When the tone now being played was handed over; nil for none. Stuck
    /// means it has not come back within two seconds: two tones in one
    /// turn, the leave sound and a machine's "has shut down", are both on
    /// their way, and neither is stuck (review of the fixes).
    nonisolated(unsafe) private static var toneWaitingSince: Date?
    private static func play(_ sound: NSSound?) {
        guard let sound else { return }
        toneLock.lock()
        let stuck = toneWaitingSince.map { Date().timeIntervalSince($0) > 2 } ?? false
        if !stuck, toneWaitingSince == nil { toneWaitingSince = Date() }
        toneLock.unlock()
        if stuck {
            AVMLog.write("Guest House: a tone left out; the one before it is still waiting on the Mac's sound output")
            return
        }
        toneQueue.async {
            toneLock.lock()
            if toneWaitingSince == nil { toneWaitingSince = Date() }
            toneLock.unlock()
            sound.play()
            toneLock.lock(); toneWaitingSince = nil; toneLock.unlock()
        }
    }

    private func speak(_ written: String, lead: TimeInterval = 0, survivesStop: Bool = false) {
        let message = Self.spokenForm(written)
        if speakWithVoiceOver(message, lead: lead, survivesStop: survivesStop) { return }
        ownVoice(message, lead: lead, keptThroughStop: survivesStop)
    }

    /// Key names are written with hyphens ("Control-Command-Escape"), in the
    /// log and in Recent Messages, and said with spaces (2026-12-09, WCAG
    /// audit W9, 3.1.6): with VoiceOver's punctuation at All a hyphen is
    /// read out as "dash" in the middle of a key's name.
    nonisolated static func spokenForm(_ written: String) -> String {
        var text = written
        // Twice: in "Control-Command-Escape" the second hyphen follows a
        // name the first pass has only just set free.
        for _ in 0..<3 {
            text = text.replacingOccurrences(
                of: #"\b(Control|Command|Option|Shift|Alt|Fn|Windows|Caps Lock|VO)-(?=[A-Za-z0-9])"#,
                with: "$1 ", options: .regularExpression)
        }
        return text
    }
}

/// What the system voice has been given and has not finished saying
/// (2026-12-09, WCAG audit F3). The voice tells it when a line begins and
/// ends; Stop Speaking asks it for the failures not yet begun.
final class OwnVoiceLines: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    private struct Line { let id: ObjectIdentifier; let text: String; let failure: Bool; var begun = false }
    private let lock = NSLock()
    private var lines: [Line] = []

    func add(_ utterance: AVSpeechUtterance, text: String, failure: Bool) {
        lock.lock(); defer { lock.unlock() }
        lines.append(Line(id: ObjectIdentifier(utterance), text: text, failure: failure))
    }

    /// The failures not yet begun, in order; every line is forgotten, as
    /// the voice is about to be stopped and drops them all.
    func takeFailuresNotBegun() -> [String] {
        lock.lock(); defer { lock.unlock() }
        let kept = lines.filter { $0.failure && !$0.begun }.map(\.text)
        lines = []
        return kept
    }

    private func forget(_ utterance: AVSpeechUtterance) {
        lock.lock(); defer { lock.unlock() }
        lines.removeAll { $0.id == ObjectIdentifier(utterance) }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        lock.lock(); defer { lock.unlock() }
        if let index = lines.firstIndex(where: { $0.id == ObjectIdentifier(utterance) }) { lines[index].begun = true }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { forget(utterance) }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { forget(utterance) }
}
