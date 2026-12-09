// MicrophoneOffLogic.swift
// Guest House — accessible virtual machines
//
// (2026-12-08, the user: a Zoom meeting in Windows where "nobody could
// hear me".) A machine's microphone is off unless chosen in its Settings,
// and QEMU then has no recording side at all: Windows records silence,
// and the only sign was QEMU logging "Could not create a backend for voice
// `adc'" each time something in Windows opened the microphone. Guest House
// now says so, once a run, with the way to turn it on.
//
// QEMU logs the same line once as it sets up the sound card at every
// start, before Windows could record anything, and Windows' own sound
// set-up opens the microphone once as it boots, with nothing recording
// (2026-12-09, tenth audit #1.12 and #3.5: 21 seconds after the start in
// both test boots of 0.4.64, 9 seconds short of the 30 that were left
// quiet then). So lines in the first two minutes don't count, and the two
// minutes are counted from the machine's last restart as well as from
// QEMU's start (VMManager.microphoneWithoutSource): a Windows restarted
// inside a run boots again. Windows machines only: Linux's sound server
// opens the microphone by itself when the desktop starts, minutes in.

import Foundation

nonisolated struct MicrophoneOffWatch {
    /// What QEMU prints when the guest opens a microphone it has no source for.
    static let marker = "Could not create a backend for voice `adc'"
    /// The start's own line comes within a second or two, and Windows'
    /// boot opened the microphone at 21 seconds in the test machines; a
    /// boot on a busy Mac, or one applying updates, takes longer. Two
    /// minutes leaves room (30 seconds until the tenth audit).
    static let quietAfterStart: TimeInterval = 120

    /// A saved session carried on boots nothing: only QEMU's own line,
    /// within a second or two of its start, is passed over.
    static let quietAfterResume: TimeInterval = 10
    /// With no answer from the agent, Windows is taken to be still
    /// starting for this long after the boot began.
    static let bootWithoutWord: TimeInterval = 600
    /// Windows' sound set-up opens the microphone as its services start;
    /// a minute after they did, an opened microphone is someone's.
    static let settledAfterServices: TimeInterval = 60

    /// Whether Windows is past its boot, so that an opened microphone is
    /// someone's recording (2026-12-09). `servicesUpFor`: how long Guest
    /// House's agent, a Windows service, has been running in this boot,
    /// nil when it gave no answer. `secondsSinceBoot`: Guest House's count
    /// since the machine began to boot. The agent's answer decides when
    /// there is one: a boot that spends ten minutes on updates starts its
    /// services, the sound service among them, only after that.
    static func pastBoot(servicesUpFor: TimeInterval?, secondsSinceBoot: TimeInterval) -> Bool {
        if let servicesUpFor { return servicesUpFor >= settledAfterServices }
        return secondsSinceBoot >= bootWithoutWord
    }

    private(set) var spoken = false

    /// True once a run: the guest tried to record, past the start, with
    /// the Mac's microphone not shared. `secondsSinceStart` is the time
    /// since the machine last began to boot: see `secondsSinceBoot`.
    mutating func shouldSpeak(_ text: String, secondsSinceStart: TimeInterval, microphoneShared: Bool) -> Bool {
        guard !spoken, !microphoneShared, text.contains(Self.marker),
              secondsSinceStart >= Self.quietAfterStart else { return false }
        spoken = true
        return true
    }

    /// How long the guest has been up when the line came: since QEMU
    /// started, or since the guest last restarted if that is later
    /// (2026-12-09, tenth audit #3.5). A restart dated after the line
    /// counts as no time at all.
    static func secondsSinceBoot(line: Date, started: Date, lastRestart: Date?) -> TimeInterval {
        let boot = lastRestart.map { max($0, started) } ?? started
        return max(0, line.timeIntervalSince(boot))
    }

    static func words(machine: String, guest: String) -> String {
        "\(guest) in \(machine) is trying to use a microphone, but this machine isn't allowed to use your Mac's microphone, so it only hears silence. Next: shut \(machine) down, open its Settings, turn on Let \(guest) use your Mac's microphone, and start it again."
    }
}

/// Finds the microphone marker in QEMU's stderr as it arrives (2026-12-09,
/// tenth audit #1.12). It was looked for in each chunk after the log's own
/// limit on lines (StderrGate), so a line that limit dropped, one cut in
/// two by the read, or a chunk that wasn't whole UTF-8, was missed. This
/// looks at the bytes themselves, before any of that, and keeps the end of
/// each chunk so a marker split across two is still found, once. Called
/// from QEMU's reader thread, one chunk at a time; it keeps its own lock,
/// as StderrGate does.
nonisolated final class MicrophoneMarkerScan: @unchecked Sendable {
    private let lock = NSLock()
    private var carried = Data()
    private let marker = Data(MicrophoneOffWatch.marker.utf8)

    init() {}

    /// True when the marker ends in this chunk.
    func sees(_ chunk: Data) -> Bool {
        lock.lock(); defer { lock.unlock() }
        var window = carried
        window.append(chunk)
        let found = window.range(of: marker) != nil
        // One byte short of a marker: a whole one can't be found twice.
        carried = Data(window.suffix(marker.count - 1))
        return found
    }
}
