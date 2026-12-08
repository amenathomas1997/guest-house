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
// start, before Windows could record anything, so lines in the first
// half minute after QEMU starts don't count. Windows machines only
// (VMManager.microphoneWithoutSource): Linux's sound server opens the
// microphone by itself when the desktop starts, minutes in.

import Foundation

nonisolated struct MicrophoneOffWatch {
    /// What QEMU prints when the guest opens a microphone it has no source for.
    static let marker = "Could not create a backend for voice `adc'"
    /// The start's own line comes within a second or two; this leaves room.
    static let quietAfterStart: TimeInterval = 30

    private(set) var spoken = false

    /// True once a run: the guest tried to record, past the start, with
    /// the Mac's microphone not shared.
    mutating func shouldSpeak(_ text: String, secondsSinceStart: TimeInterval, microphoneShared: Bool) -> Bool {
        guard !spoken, !microphoneShared, text.contains(Self.marker),
              secondsSinceStart >= Self.quietAfterStart else { return false }
        spoken = true
        return true
    }

    static func words(machine: String, guest: String) -> String {
        "\(guest) in \(machine) is trying to use a microphone, but this machine isn't allowed to use your Mac's microphone, so it only hears silence. Next: shut \(machine) down, open its Settings, turn on Let \(guest) use your Mac's microphone, and start it again."
    }
}
