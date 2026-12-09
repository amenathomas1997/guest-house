// Glossary.swift
// Guest House — accessible virtual machines
//
// Words Guest House Uses (2026-12-09, WCAG audit F19 and W8, criteria 3.1.3
// Unusual Words and 3.1.4 Abbreviations). Guest House shows and says
// technical words and abbreviations, such as ISO, TPM and QEMU, that it
// never explained, and there was no glossary anywhere. Help, Words Guest
// House Uses opens this list: each word with one or two plain sentences,
// a row each, the word a heading, so VoiceOver and a braille display read
// it word by word and VO-Command-H moves from word to word. Typing in the
// search field narrows the list.
//
// When a new technical word reaches a window or a spoken line, add it here.

import AppKit
import SwiftUI

struct GlossaryEntry: Identifiable {
    let word: String
    let meaning: String
    var id: String { word }
}

@MainActor
enum Glossary {
    /// In alphabetical order, as shown.
    static let entries: [GlossaryEntry] = [
        GlossaryEntry(word: "3D graphics",
                      meaning: "Pictures with depth, drawn by the graphics chip, as games and some apps do. In Guest House it is an experimental setting for Windows machines."),
        GlossaryEntry(word: "Agent, guest agent",
                      meaning: "A small program that Guest House installs inside a Windows or Linux machine. Guest House asks it to do things there, such as take a file or shut the machine down."),
        GlossaryEntry(word: "API key",
                      meaning: "A long password that lets a program use an online service in your name. Describe Screen with Claude needs your own key from Anthropic."),
        GlossaryEntry(word: "ARM, ARM64, arm64, aarch64",
                      meaning: "The kind of processor in a Mac with Apple silicon. These are four names for the same thing. A machine in Guest House needs the ARM version of Windows or Linux."),
        GlossaryEntry(word: "avmctl",
                      meaning: "A command you can type in Terminal to control Guest House, for example to start a machine. The name is short for AVM control; AVM was Guest House's earlier name."),
        GlossaryEntry(word: "BitLocker",
                      meaning: "The part of Windows that locks a drive so that only you can read it. If Windows cannot unlock the drive by itself, it asks for the recovery key."),
        GlossaryEntry(word: "Checksum",
                      meaning: "A long number worked out from a file. If the number Guest House works out matches the one the file's maker publishes, the download arrived undamaged."),
        GlossaryEntry(word: "Diagnostic log",
                      meaning: "A text file where Guest House writes what it did and what went wrong. To keep a copy, choose File, then Save Diagnostic Log. Report a Problem, in the Help menu, puts the end of it in your report."),
        GlossaryEntry(word: "Direct3D, DirectX",
                      meaning: "Microsoft's names for the part of Windows that games and some apps use to draw 3D graphics."),
        GlossaryEntry(word: "Disk image",
                      meaning: "One file on your Mac that holds a machine's whole drive."),
        GlossaryEntry(word: "Enter",
                      meaning: "To send your Mac's keyboard into a machine, so that what you type goes to Windows, Linux or macOS there. Control-Command-Escape brings the keyboard back to the Mac."),
        GlossaryEntry(word: "Firmware",
                      meaning: "The first small program a computer runs when it starts, before Windows or Linux. Each machine has its own, and it keeps a few settings, such as which drive to start from."),
        GlossaryEntry(word: "Force Stop",
                      meaning: "Turns a machine off at once, like pulling the plug. Unsaved work in the machine is lost. Shut Down is the safe way."),
        GlossaryEntry(word: "GPU",
                      meaning: "Short for graphics processing unit: the graphics chip, the part of your Mac that draws pictures."),
        GlossaryEntry(word: "Guest",
                      meaning: "The system that runs inside a virtual machine, such as Windows. Your Mac is called the host."),
        GlossaryEntry(word: "Helper, USB helper",
                      meaning: "A part of Guest House that runs beside it and hands USB devices, Bluetooth devices and a keyboard for Windows to a machine. macOS asks you to allow it in Login Items."),
        GlossaryEntry(word: "HID",
                      meaning: "Short for human interface device: a keyboard, a mouse, a braille display or a game controller."),
        GlossaryEntry(word: "Input Monitoring",
                      meaning: "A permission in System Settings, under Privacy and Security. macOS asks for it before an app may read the keys of a keyboard. Guest House needs it for a keyboard that types only into Windows."),
        GlossaryEntry(word: "Install media",
                      meaning: "The installer disc that Guest House builds from your installer file, with its own answers added, so that Windows or Linux installs without asking you questions."),
        GlossaryEntry(word: "Installer image",
                      meaning: "Another name for an installer file. See ISO and IPSW."),
        GlossaryEntry(word: "IPSW",
                      meaning: "Apple's installer file for macOS. Its name ends in .ipsw."),
        GlossaryEntry(word: "ISO",
                      meaning: "An installer file for Windows or Linux: a copy of an installer disc in one file. Its name ends in .iso."),
        GlossaryEntry(word: "JAWS",
                      meaning: "A screen reader for Windows, from Freedom Scientific."),
        GlossaryEntry(word: "Login Items",
                      meaning: "The list in System Settings, under General, of the apps and helpers that may start when you log in."),
        GlossaryEntry(word: "Narrator",
                      meaning: "The screen reader that comes with Windows."),
        GlossaryEntry(word: "NVDA",
                      meaning: "A free screen reader for Windows, from NV Access."),
        GlossaryEntry(word: "Orca",
                      meaning: "The screen reader that comes with Linux desktops such as Ubuntu's."),
        GlossaryEntry(word: "PIN",
                      meaning: "A short number you type in place of a password to sign in to Windows."),
        GlossaryEntry(word: "QEMU",
                      meaning: "The free software inside Guest House that runs Windows and Linux machines. You never use it directly."),
        GlossaryEntry(word: "Recovery key",
                      meaning: "A long number that Windows gives you when BitLocker locks a drive. Windows asks for it when it cannot unlock the drive by itself. Keep it somewhere outside the machine."),
        GlossaryEntry(word: "Remote Desktop, RDP",
                      meaning: "A way to use a machine from another app or another computer, over the network, for example from Microsoft's Windows App. RDP is short for Remote Desktop Protocol."),
        GlossaryEntry(word: "Restore point",
                      meaning: "A copy of a machine as it was at one moment. You can take the machine back to it from the machine's Settings, under Startup and Recovery."),
        GlossaryEntry(word: "Save, saved session",
                      meaning: "Save keeps a running machine exactly as it is, open apps and all, and stops it. The next Start carries on from there."),
        GlossaryEntry(word: "Screen reader",
                      meaning: "A program that speaks what is on the screen and shows it on a braille display: VoiceOver on the Mac; NVDA, JAWS or Narrator in Windows; Orca in Linux."),
        GlossaryEntry(word: "Secure Boot",
                      meaning: "A check, each time a computer starts, that its system has not been tampered with. Windows 11 expects it."),
        GlossaryEntry(word: "Shared folder",
                      meaning: "A folder that is on your Mac and in a machine at the same time. Choose it in the machine's Settings, under Sharing."),
        GlossaryEntry(word: "Snapshot",
                      meaning: "Another word for a restore point."),
        GlossaryEntry(word: "SPICE",
                      meaning: "The free software that carries a machine's screen, sound and clipboard between the machine and Guest House. The SPICE agent and spice-webdavd are its parts inside the machine: the first for the clipboard and the pointer, the second for the shared folder."),
        GlossaryEntry(word: "Template",
                      meaning: "A machine kept as a pattern. New Machine from Template makes a copy of it that is ready to use."),
        GlossaryEntry(word: "TPM",
                      meaning: "Short for Trusted Platform Module: a security chip. Windows 11 needs one, so each Windows machine has one made of software. It keeps the keys for your PIN and for BitLocker."),
        GlossaryEntry(word: "USB",
                      meaning: "Short for Universal Serial Bus: the common plug for keyboards, braille displays, drives and other devices."),
        GlossaryEntry(word: "UTM",
                      meaning: "Another free app that runs virtual machines on a Mac. Guest House can export a Windows or Linux machine for it."),
        GlossaryEntry(word: "Virtual machine, machine",
                      meaning: "A computer made of software that runs inside Guest House, with its own Windows, Linux or macOS, its own drive and its own settings."),
        GlossaryEntry(word: "virtio",
                      meaning: "Hardware made of software, designed for virtual machines: drives, the network and more. It is faster than a copy of real hardware. Windows needs drivers for it, and Guest House installs them."),
        GlossaryEntry(word: "VO",
                      meaning: "Short for the VoiceOver keys: Control and Option held together. VO-Command-H means Control-Option-Command-H."),
        GlossaryEntry(word: "Windows key, Super",
                      meaning: "The key with the Windows logo on a PC keyboard. In a machine, your Mac's Command key is the Windows key. Linux calls it Super."),
        GlossaryEntry(word: "xrdp",
                      meaning: "The free software that lets a Linux machine be used through Remote Desktop."),
    ]

    /// The entries whose word or meaning holds what was typed.
    static func matching(_ query: String) -> [GlossaryEntry] {
        let wanted = query.trimmingCharacters(in: .whitespaces)
        guard !wanted.isEmpty else { return entries }
        return entries.filter {
            $0.word.localizedCaseInsensitiveContains(wanted) || $0.meaning.localizedCaseInsensitiveContains(wanted)
        }
    }

    static func countWords(_ count: Int, searching: Bool) -> String {
        switch (count, searching) {
        case (0, _): return "No word matches. Try fewer letters."
        case (1, true): return "1 word matches."
        case (_, true): return "\(count) words match."
        default: return "\(count) words."
        }
    }

    private static var window: NSWindow?

    static func show() {
        if window == nil {
            let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 560),
                                 styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                 backing: .buffered, defer: false)
            panel.title = "Words Guest House Uses"
            panel.isReleasedWhenClosed = false
            panel.contentMinSize = NSSize(width: 360, height: 300)
            panel.contentView = NSHostingView(rootView: GlossaryView { window?.close() })
            panel.center()
            window = panel
        }
        AVMLog.write("Guest House: Help menu — Words Guest House Uses shown")
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// How many words the search left, to VoiceOver and its braille
    /// display, without moving from the search field (4.1.3). Not through
    /// Announcer: it is not a message to keep, and needs no sound. With
    /// VoiceOver off, the count shown under the field says the same.
    static func sayCount(_ words: String) {
        guard NSWorkspace.shared.isVoiceOverEnabled, let window, window.isKeyWindow else { return }
        NSAccessibility.post(element: window, notification: .announcementRequested, userInfo: [
            .announcement: words,
            .priority: NSAccessibilityPriorityLevel.low.rawValue,
        ])
    }
}

struct GlossaryView: View {
    let close: () -> Void
    @State private var query = ""
    @State private var selection: String?
    @State private var countTask: Task<Void, Never>?

    var body: some View {
        let shown = Glossary.matching(query)
        let searching = !query.trimmingCharacters(in: .whitespaces).isEmpty
        VStack(alignment: .leading, spacing: 12) {
            Text("Words Guest House Uses")
                .font(TextSize.font(.title2))
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h1)
            Text("The technical words and short forms that Guest House shows or says, each with what it means. They are in alphabetical order.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline) {
                Text("Search the words")
                    .font(TextSize.font(.body))
                    .accessibilityHidden(true)
                TextField("Search the words", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .font(TextSize.font(.body))
                    .accessibilityLabel("Search the words")
                    .accessibilityHint("Type part of a word. The list below shows only the words that match.")
                if searching {
                    Button("Show All Words") { query = "" }
                }
            }
            Text(Glossary.countWords(shown.count, searching: searching))
                .font(TextSize.font(.callout))
            List(shown, selection: $selection) { entry in
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.word)
                        .font(TextSize.font(.headline))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHeading(.h2)
                    Text(entry.meaning)
                        .font(TextSize.font(.body))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 3)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .listStyle(.inset)
            .accessibilityLabel("Words and what they mean")
            HStack {
                Spacer()
                Button("Close", action: close)
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(minWidth: 360, idealWidth: 600, maxWidth: .infinity,
               minHeight: 300, idealHeight: 560, maxHeight: .infinity)
        .textSizeRoot()
        .onChange(of: query) { _ in
            // Once the typing has stopped for a second, not at every letter.
            countTask?.cancel()
            countTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                let now = Glossary.matching(query)
                Glossary.sayCount(Glossary.countWords(now.count, searching: !query.trimmingCharacters(in: .whitespaces).isEmpty))
            }
        }
    }
}
