// AppPreferencesView.swift
// Guest House — accessible virtual machines
//
// Guest House's own Settings (2026-10-30, the user's request): Command-Comma from
// any Guest House window, the list or a machine's, as every Mac app has it. What
// belongs to Guest House as a whole lives here; what belongs to one machine stays
// in that machine's Settings (Command-Option-Comma on the list).
// Categories in the same toolbar as a machine's Settings
// (SettingsCategoryBar), so VoiceOver meets one way of moving around both.

import AppKit
import Combine
import SwiftUI

enum PreferencesCategory: String, CaseIterable, Identifiable, SettingsCategoryItem {
    case general, startup, watching, keyboard, devices

    var id: Self { self }

    var title: String {
        switch self {
        case .general: return "General"
        case .startup: return "Startup and Background"
        case .watching: return "Watching Machines"
        case .keyboard: return "Keyboard"
        case .devices: return "Devices"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .startup: return "power"
        case .watching: return "eye"
        case .keyboard: return "keyboard"
        case .devices: return "cable.connector"
        }
    }
}

/// Which category Settings shows, so a menu item or button can open it on
/// one.
@MainActor
final class AppPreferences: ObservableObject {
    static let shared = AppPreferences()
    @Published var category: PreferencesCategory = .general

    /// Opens Guest House's Settings on a category, from the list's buttons and
    /// the menus. Through the Guest House menu's own Settings item: SwiftUI's
    /// openSettings needs macOS 14, and showSettingsWindow: does nothing
    /// from macOS 14 on.
    static func open(_ category: PreferencesCategory? = nil) {
        if let category { shared.category = category }
        NSApp.activate(ignoringOtherApps: true)
        guard let appMenu = NSApp.mainMenu?.items.first?.submenu,
              let index = appMenu.items.firstIndex(where: { $0.keyEquivalent == "," && $0.keyEquivalentModifierMask == .command })
        else {
            AVMLog.write("Guest House: Settings — the Guest House menu has no Settings item")
            return
        }
        appMenu.performActionForItem(at: index)
    }
}

struct AppPreferencesView: View {
    @EnvironmentObject var vmStore: VMStore
    @EnvironmentObject var updater: AVMUpdater
    @ObservedObject private var preferences = AppPreferences.shared
    /// The category it opens on, for the accessibility audit.
    var startCategory: PreferencesCategory?

    @State private var capsLockKey = CapsLockRemapper.shared.isEnabled
    @AppStorage(GuestWatchSettings.restartReaderKey) private var restartReader = true
    @AppStorage("PointerWayOutOff") private var pointerWayOutOff = false
    @AppStorage("MachineBarHiddenInMachine") private var machineBarHidden = false
    @AppStorage(GuestWatchSettings.pointBeforeUpdatesKey) private var pointBeforeUpdates = false
    @AppStorage(GuestWatchSettings.holdWhileInMachineKey) private var holdWhileInMachine = true
    @AppStorage(GuestWatchSettings.useSavedSetupKey) private var useSavedSetup = false
    @AppStorage(UpdateChannels.earlyKey) private var earlyUpdates = false
    @State private var macShortcutsAllowed = MacShortcutsInMachine.allowed
    // fork-only
    @AppStorage(UsageCounts.choiceKey) private var usageCountsChoice = ""
    @AppStorage(UsageCounts.detailKey) private var usageCountsDetail = ""
    // /fork-only
    @AppStorage(ClaudeDescribe.enabledKey) private var describeWithClaude = false
    @State private var claudeKeyText = ""
    // 2026-12-09, WCAG audit F10 (1.4.4): Guest House's own text size.
    @AppStorage(TextSize.key) private var textSizePercent = 100
    // 2026-12-09, WCAG audit F3 (1.4.2) and F9 (2.2.4, 3.2.5): each starts
    // as Guest House was before the setting existed (Announcer.swift).
    @AppStorage(Announcer.voiceVolumeKey) private var voiceVolume = 100.0
    @AppStorage(Announcer.playSoundsKey) private var playSounds = true
    @AppStorage(Announcer.speakProgressKey) private var speakProgress = true
    @AppStorage(Announcer.holdUntilAskedKey) private var holdUntilAsked = false

    private var category: PreferencesCategory { startCategory ?? preferences.category }

    var body: some View {
        VStack(spacing: 0) {
            SettingsCategoryBar(selection: Binding(get: { category }, set: { preferences.category = $0 }),
                                categories: PreferencesCategory.allCases)
                .padding(.top, 12)
                .padding(.bottom, 8)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(category.title)
                        .font(TextSize.font(.title2))
                        .accessibilityLabel("Guest House Settings: \(category.title)")
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHeading(.h1)
                    switch category {
                    case .general: general
                    case .startup: BackgroundSettingsControls()
                    case .watching: watching
                    case .keyboard: keyboard
                    case .devices: devices
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
        }
        // 2026-12-09, WCAG audit F10 (1.4.4, 1.4.10): any size from 560 by
        // 360 up; it was fixed at 560 by 520, so larger text had no room and
        // a small screen no way to make it fit. Not narrower: the five
        // category buttons need the width. Everything below them scrolls.
        .frame(minWidth: 560, idealWidth: 560, maxWidth: .infinity,
               minHeight: 360, idealHeight: 520, maxHeight: .infinity)
        .textSizeRoot()
        // SwiftUI's Settings window has no resize control of its own.
        .background(WindowAccessor { window in
            if !window.styleMask.contains(.resizable) { window.styleMask.insert(.resizable) }
        })
    }

    // MARK: General

    private var general: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Check for updates automatically", isOn: Binding(
                get: { updater.checksAutomatically },
                set: { updater.checksAutomatically = $0 }))
            Text("Guest House looks for a new version when it opens and every 15 minutes, and asks before installing one.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Get new versions early, as a tester", isOn: $earlyUpdates)
                .accessibilityHint("New versions reach you about a day before everyone else, so they've been through less testing")
            HStack {
                Button("Check for Updates Now") { updater.checkForUpdates() }
                    .disabled(!updater.canCheckForUpdates)
                Button("What's New") { ReleaseNotes.showRecent() }
                    .accessibilityHint("Shows what changed in this version of Guest House and the two before it")
            }
            // fork-only
            // Anonymous usage counts (2026-11-14, UsageCountsSender.swift).
            Toggle("Share anonymous usage counts with Full Circle AT", isOn: Binding(
                get: { usageCountsChoice == "yes" },
                set: { UsageCountsSender.set($0) }))
                .accessibilityHint("Once a day, tells Full Circle AT that a copy of Guest House is in use, with no name or install number")
            Text("With this on, Guest House sends one small message a day, so I know how many people use it and what they run. It holds only what is listed below, and never your name, an install number, your machines' names, anything you type, or any files. Every message is also written to the diagnostic log.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            if usageCountsChoice == "yes" {
                Toggle("Include features used, install results and unexpected quits", isOn: Binding(
                    get: { usageCountsDetail == "yes" },
                    set: { UsageCountsSender.setDetail($0) }))
                    .accessibilityHint("Adds which features were used by name, whether installs finished, which screen readers your machines have, and roughly how long you have used Guest House")
            }
            if let example = UsageCountsSender.todaysMessage(ignoringLast: true, withDetail: usageCountsChoice == "yes" && usageCountsDetail == "yes") {
                Text("What it would send today: \(UsageCounts.summary(example)).")
                    .font(TextSize.font(.callout))
                    .fixedSize(horizontal: false, vertical: true)
            }
            // /fork-only
            Text("Each virtual machine's own settings, such as its memory, devices and shared folder, are in its Settings: select it in the list and press Command-Option-Comma.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            textSize
            speechAndSounds
        }
    }

    // MARK: Text size (2026-12-09, WCAG audit F10: 1.4.4, 1.4.8)

    private var textSize: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Text")
                .font(TextSize.font(.headline))
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h2)
            Picker("Text size", selection: $textSizePercent) {
                ForEach(TextSize.choices, id: \.self) { percent in
                    Text(percent == 100 ? "100 percent (standard)" : "\(percent) percent").tag(percent)
                }
            }
            .pickerStyle(.menu)
            .fixedSize()
            .accessibilityLabel("Text size")
            Text("Larger text in Guest House's own windows. Windows that are open change when you open them again.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Speech and sounds (2026-12-09, WCAG audit F3: 1.4.2; F9: 2.2.4, 3.2.5)

    private var speechAndSounds: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Speech and sounds")
                .font(TextSize.font(.headline))
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h2)
            HStack {
                Text("Volume of Guest House's own voice")
                    .accessibilityHidden(true)
                Slider(value: $voiceVolume, in: 10...100, step: 10)
                    .frame(minWidth: 140, maxWidth: 220)
                    .accessibilityLabel("Volume of Guest House's own voice")
                    .accessibilityValue("\(Int(voiceVolume)) percent")
                Text("\(Int(voiceVolume)) percent")
                    .accessibilityHidden(true)
                // That voice itself, even with VoiceOver on, which would
                // otherwise say the line in its own voice at its own volume.
                Button("Try It") {
                    Announcer.shared.tryOwnVoice("This is Guest House's own voice at \(Int(voiceVolume)) percent.")
                }
                .accessibilityLabel("Try It: hear Guest House's own voice at this volume")
            }
            Text("This is the voice Guest House uses when VoiceOver is off, or when VoiceOver can't be given a message. The Left and Right Arrow keys change it by 10 percent. It does not change VoiceOver's volume: when VoiceOver speaks for Guest House, VoiceOver's own volume applies.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Play sounds", isOn: $playSounds)
            Text("The short sounds with a message: one for success, one for a problem, one for information, a rising pair when your keyboard goes into a machine and a falling pair when it comes back. With this off, Guest House still says the words.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Speak progress automatically", isOn: $speakProgress)
            Text("Guest House says how far a download, an export or a long copy has got as it goes. With this off, it says progress only when you ask, for example with Speak Progress, Command-P, in a download window. The start, the end and any problem are still said.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Hold notices that can wait until I ask", isOn: $holdUntilAsked)
                .onChange(of: holdUntilAsked) { on in
                    // Turned off with notices waiting: they are said now.
                    if !on, Announcer.shared.heldCount > 0 { Announcer.shared.sayHeldMessages() }
                }
            Text("With this on, notices that need nothing from you, such as a backup that finished or a new version being available, are kept and not spoken. To hear them, choose Virtual Machine, then Say Held Messages, Command-Option-Shift-N. Problems, and anything you must act on, are always said at once. This is as well as the setting under Watching Machines, which holds such notices only while a machine's screen reader talks.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Text("To stop Guest House's own voice, choose Virtual Machine, then Stop Speaking, Command-Option-Shift-X. To hear the last message again, choose Say Last Message Again, Command-Option-Shift-A. Everything Guest House has said is in Recent Messages, in the Window menu, Command-Shift-J. These work while your keyboard is in a Windows or Linux machine too, except Recent Messages.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Button("Recent Messages…") { RecentMessages.show() }
                .accessibilityHint("Opens the list of everything Guest House has said since it opened")
        }
    }

    // MARK: Watching Machines (2026-10-31, GuestWatch.swift)

    private var watching: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("While a Windows or Linux machine runs, Guest House watches for what you'd otherwise need someone to see.")
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Start a screen reader again when it stops", isOn: $restartReader)
            Text("If NVDA, JAWS or Orca stops in a machine, Guest House presses its start key there: Control-Alt-N for NVDA, Control-Alt-J for JAWS, Super-Alt-S for Orca in GNOME. Guest House also starts the screen reader you chose for Windows if it hasn't started a minute after you sign in.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Put my saved screen reader setup in each new machine", isOn: $useSavedSetup)
                .accessibilityHint("Save a setup first, with Virtual Machine, Save Screen Reader Setup, from a machine set up as you like it.")
            Toggle("Hold Guest House's updates while a machine's screen reader talks", isOn: $holdWhileInMachine)
            Text("While your keyboard is in a machine and its screen reader is running, Guest House's routine updates, such as new text on its screen, wait instead of talking over it, and Guest House says them when you come back to the Mac. Anything you asked for, and anything that needs you, is said at once.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Take a restore point before updates", isOn: $pointBeforeUpdates)
            Text("When updates are waiting, Guest House takes a restore point with the machine running, at most once a day, keeping only the newest. If the machine doesn't come back from its restart, Guest House says how to go back. Off unless you turn it on: in testing, Windows sometimes didn't come back from the restart after one of these points. Not while devices are sent to the machine, and only for machines that can take restore points while running.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Text("Guest House always warns when a machine's disk, or your Mac's, is nearly full.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            // Describe Screen (2026-10-31, DescribeScreen.swift).
            Text("Describe Screen")
                .font(TextSize.font(.headline))
                .accessibilityAddTraits(.isHeader)
            Text("Virtual Machine, Describe Screen (Command-Option-Shift-O) says what a machine's screen looks like: its colour, and its text by where it is. Your Mac does this itself; nothing leaves it.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Describe screens with Claude", isOn: $describeWithClaude)
                .accessibilityHint("Sends a picture of the machine's screen to Anthropic's Claude for a fuller description. Guest House asks before the first one for each machine.")
            Text("For a fuller description, Guest House can send a picture of the screen to Anthropic's Claude. It needs your Anthropic API key, kept in your keychain, and Guest House asks before the first picture from each machine. Whatever is on the screen goes with it.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            if describeWithClaude {
                HStack {
                    SecureField("Anthropic API key", text: $claudeKeyText)
                        .accessibilityHint(ClaudeKey.load() == nil ? "No key is kept yet." : "A key is kept. Type a new one to replace it.")
                    Button("Save Key") {
                        let saved = ClaudeKey.save(claudeKeyText.trimmingCharacters(in: .whitespacesAndNewlines))
                        claudeKeyText = ""
                        Announcer.shared.announce(saved ? "The API key is in your keychain." : "The API key couldn't be kept in your keychain.", tone: saved ? .success : .failure)
                    }
                    .disabled(claudeKeyText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    // MARK: Keyboard

    private var keyboard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Use Caps Lock as the screen reader key in Windows", isOn: Binding(
                get: { capsLockKey },
                set: { on in
                    capsLockKey = on
                    UserDefaults.standard.set(on, forKey: CapsLockRemapper.enabledKey)
                    AVMLog.write("Guest House: Settings — Caps Lock as the screen reader key \(on ? "on" : "off")")
                }))
            Text("NVDA, JAWS and Narrator can use Caps Lock as their key. A Mac sends Caps Lock only when it's pressed and let go, so while your keyboard is in Windows, Guest House has the Mac send it as a key Windows can hold. Your Mac's Caps Lock is back as it was when your keyboard returns to the Mac. Changes take effect the next time you go into Windows.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            // The Mac's own shortcuts (2026-11-16, MacShortcutsInMachine).
            Text("The Mac's shortcut keys")
                .font(TextSize.font(.headline))
                .accessibilityAddTraits(.isHeader)
            Text(macShortcutsAllowed
                 ? "Guest House turns the Mac's own shortcuts off while your keyboard is in a machine, so keys such as Control with the arrows, Control-Space and Command-Space reach it. They come back the moment you return to the Mac. VoiceOver's Command-F5 always stays."
                 : "Your Mac may keep some keys for its own shortcuts, such as Control with the arrows for Mission Control and Spaces, Control-Space for switching keyboard languages, and Command-Space for Spotlight. Those never reach a machine. If you allow Guest House under Accessibility, it turns those shortcuts off only while your keyboard is in a machine, and they come back the moment you return to the Mac.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            if !macShortcutsAllowed {
                Button("Give Machines the Mac's Shortcut Keys…") {
                    MacShortcutsInMachine.ask()
                    Announcer.shared.announce("macOS asks next. Choose Open System Settings, then turn on Guest House under Accessibility. It takes effect the next time your keyboard goes into a machine.", tone: .info)
                }
                .accessibilityHint("Opens macOS's request to allow Guest House under Accessibility")
            }
            // Command-Option for Control-Alt (2026-11-16, ControlAltStandIn).
            Text(ControlAltStandIn.settingsHeading)
                .font(TextSize.font(.headline))
                .accessibilityAddTraits(.isHeader)
            Text(ControlAltStandIn.settingsWords)
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Text("To return to the Mac from Windows, press Control-Command-Escape. A second keyboard just for Windows is chosen in a machine's Settings, under Devices.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            // 2026-12-09, WCAG audit F16 (2.1.1, 2.5.6): the pointer's way
            // back to the Mac and the bar in a machine's window, both here
            // as well as where they act.
            Text("Returning to the Mac with the pointer")
                .font(TextSize.font(.headline))
                .accessibilityAddTraits(.isHeader)
            Toggle("Return to the Mac when the pointer is pushed against the top edge of a machine's screen", isOn: Binding(
                get: { !pointerWayOutOff },
                set: { on in
                    pointerWayOutOff = !on
                    AVMLog.write("Guest House: Settings — the pointer's way back to the Mac \(on ? "on" : "off")")
                }))
            Toggle("Hide the bar in a machine's window while the keyboard is in the machine", isOn: $machineBarHidden)
            Text("Push the pointer against the top edge of the machine's screen and keep pushing for about a second and a half, and your keyboard and pointer come back to the Mac. The bar in a machine's window has a Return to Mac button too. The pointer's way back is off for a machine while it uses 3D graphics, where games push against the edges. With the bar hidden and the pointer's way back turned off, Control-Command-Escape is the only way back.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
        }
        // 2026-12-09, tenth audit #4.6: read again when this pane appears and
        // when Guest House comes back to the front. It was read once, so
        // after Guest House was turned on under Accessibility the text still
        // said the Mac may keep those keys, and the button was still there.
        .onAppear { macShortcutsAllowed = MacShortcutsInMachine.allowed }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            macShortcutsAllowed = MacShortcutsInMachine.allowed
        }
    }

    // MARK: Devices

    private var devices: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button("Restart USB Helper") {
                Task { await USBRedirectController.shared.restartHelper() }
            }
            .accessibilityHint("Returns USB devices to the Mac and restarts the part of Guest House that sends them to a virtual machine. Use it if a device won't go across.")
            Text("The USB helper is the part of Guest House that sends USB devices, Bluetooth devices and a keyboard for Windows to a virtual machine. If a device won't go across, or stays with Windows when it shouldn't, restart it here.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            Text("Which devices a machine uses is in its Settings, under Devices.")
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
