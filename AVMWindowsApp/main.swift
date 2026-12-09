// main.swift
// AVMWindowsApp — one Windows app in the Mac's Command-Tab list
//
// (2026-10-29, the user's request.) Guest House copies this small program into an
// app bundle of its own for each app open in a running Windows machine
// (AVM/WindowsApps.swift), named for it, "Microsoft Word (Amena-PC)", so
// Command-Tab lists it; Guest House quits it when the app closes or the machine
// stops. It has one window, which VoiceOver reads on the way in, and one
// command: Command-Shift-E, as Guest House's own Enter, which asks Guest House, through
// its control socket, to bring the app forward in Windows and lock the
// keyboard into it. Control-Command-Escape comes back, as always. Since
// 2026-12-01 switching to it with Command-Tab does the same by itself.
// Its window shows whenever Guest House didn't go into Windows, with the
// reason (2026-12-09).
//
// Pinned (2026-10-30): Keep in Dock and Applications makes a lasting copy
// in /Applications/Guest House Windows Apps (the home folder's Applications when
// that can't be written), in the Dock too; Guest House makes it again when Guest House
// itself changes. Keep and Remove are in its Dock menu too (2026-12-09),
// the one place still reached with the keyboard now that switching to it
// goes straight into Windows. Opened by the
// person, from there or the Dock, rather than by Guest House (which passes
// --avm-opened), it asks Guest House to open its app: Guest House opens if it isn't, the
// machine starts if it isn't running, and once Windows is signed in the
// app opens and the keyboard goes into it. A click on its Dock icon while
// it runs does the same, and so does Command-Shift-E.
//
// A machine's own app (AVMKind = machine, 2026-10-30): one for each
// running machine, named for it, so Command-Tab switches between machines.
// Switched to, or clicked in the Dock, it hands the front to Guest House and asks
// it to enter the machine ("enter-machine"): its window comes forward with
// the keyboard in it. Its window shows only if Guest House couldn't.
//
// Everything it needs is in its Info.plist, written by Guest House: AVMAppName,
// AVMAppKey (the Windows helper's key for the app), AVMMachineID,
// AVMMachineName, AVMControlSocket, AVMBundleID (Guest House's own) and AVMPinned.

import AppKit

/// What every stand-in has: its window, which VoiceOver reads, and its
/// requests to Guest House. Its kind decides the rest (2026-10-30 cleanup: one
/// class with "if a machine" in each delegate method):
/// WindowsAppStandIn and MachineStandIn.
class StandIn: NSObject, NSApplicationDelegate {
    let info = Bundle.main.infoDictionary ?? [:]
    var appName: String { info["AVMAppName"] as? String ?? "Windows app" }
    var machineName: String { info["AVMMachineName"] as? String ?? "Windows" }
    /// Opened by the person, not by Guest House, which passes --avm-opened.
    var openedByPerson: Bool { !CommandLine.arguments.contains("--avm-opened") }
    var window: NSWindow?
    var status: NSTextField?
    private var asking = false
    private static let noAnswer = "Guest House didn't answer. Open Guest House, then try again."
    /// The window's own line, put back once Guest House has gone into Windows.
    private var usualText = ""
    // 2026-12-09, tenth audit #5.5 and #3.7: every time this app became
    // active was taken for the person switching to it. macOS also makes an
    // app active when the one in front hides or quits, and switching to its
    // window to read a refusal asked again. What is known of an activation:
    private let launched = Date()
    private var quitting = false
    /// When Guest House was last asked, or last answered.
    private var lastHandOver = Date.distantPast
    /// When the window last showed that Guest House couldn't.
    private var refused = Date.distantPast
    /// When the app that had been in front last hid or quit.
    /// 2026-12-09, found by the Command-Tab live test on a busy Mac: any
    /// app hiding or quitting counted as "macOS chose this app as the next
    /// in line", so a switch here made within a second and a half of some
    /// unrelated app quitting in the background (a helper, another app's
    /// test) showed this window and never went into Windows. macOS only
    /// chooses the next app when the one in front leaves, so only the app
    /// last seen in front counts (frontBefore).
    private var otherAppLeft = Date.distantPast
    /// The other app last seen to be, or to stop being, the active one:
    /// the one in front before this app was.
    private var frontBefore: pid_t? = NSWorkspace.shared.frontmostApplication?.processIdentifier
    /// When Guest House was last seen to be the active app.
    private var guestHouseActive = Date.distantPast
    private var activations = 0
    private var watching: [NSObjectProtocol] = []

    /// A refusal under half a minute old that still holds: Guest House has
    /// not been the active app since it was given.
    /// 2026-12-09, review of the tenth audit's fixes: for the half minute,
    /// switching here only showed the refusal again, and the refusal for a
    /// question open in Guest House ends "Next: answer it, then switch to
    /// Word again". The person answered it in Guest House, switched back
    /// inside the half minute, and was shown the old refusal, with nothing
    /// asked. The same for any refusal whose cause is put right in Guest
    /// House (a machine started there). Once Guest House has been in
    /// front, what it refused may have been put right, so it is asked again.
    /// Coming back from any other app still only shows the refusal, to read.
    private var refusalStands: Bool {
        Date().timeIntervalSince(refused) < 30 && guestHouseActive < refused
    }

    override init() {
        super.init()
        let me = ProcessInfo.processInfo.processIdentifier
        let guestHouse = info["AVMBundleID"] as? String
        for name in [NSWorkspace.didHideApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            watching.append(NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                let pid = app?.processIdentifier
                // 2026-12-09, review of the tenth audit's fixes: not Guest
                // House hiding itself. With Run in Background on and a
                // keyboard for Windows held, Guest House hides the moment it
                // stops being the active app (BackgroundMode), which is the
                // moment the person switches here from it: that was taken
                // for "another app left", and the switch showed this window
                // and no longer went into Windows. Guest House quitting
                // still counts: handing over then would open it again.
                let guestHouseHid = name == NSWorkspace.didHideApplicationNotification
                    && guestHouse != nil && app?.bundleIdentifier == guestHouse
                MainActor.assumeIsolated {
                    if let pid, pid != me, !guestHouseHid, pid == self?.frontBefore { self?.otherAppLeft = Date() }
                }
            })
        }
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.didDeactivateApplicationNotification] {
            watching.append(NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let pid = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.processIdentifier
                MainActor.assumeIsolated {
                    if let pid, pid != me { self?.frontBefore = pid }
                }
            })
        }
        watching.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let isGuestHouse = guestHouse != nil && app?.bundleIdentifier == guestHouse
            MainActor.assumeIsolated {
                if isGuestHouse { self?.guestHouseBecameActive() }
            }
        })
    }

    /// Guest House is the active app: a refusal it gave before now no
    /// longer holds (refusalStands), and its window goes, as it says how
    /// things stood then.
    private func guestHouseBecameActive() {
        let held = refusalStands
        guestHouseActive = Date()
        guard held, !NSApp.isActive else { return }
        window?.orderOut(nil)
        setText(usualText)
    }

    /// The window has just shown that Guest House couldn't. Guest House may
    /// have come forward already to show why (its own question), before its
    /// answer arrived here: that counts as its having been active since,
    /// as the person is in Guest House now, and switching here from it is
    /// the "switch to Word again" its answer asks for.
    private func noteRefused(guestHouseMayBeInFront: Bool = true) {
        refused = Date()
        guard guestHouseMayBeInFront, let guestHouse = info["AVMBundleID"] as? String,
              NSWorkspace.shared.frontmostApplication?.bundleIdentifier == guestHouse else { return }
        guestHouseActive = Date()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {}
    func applicationDidBecomeActive(_ notification: Notification) {}
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { true }
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? { nil }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        quitting = true
        return .terminateNow
    }

    /// Left: a hand-over not yet sent is dropped, and the window goes, as it
    /// says how things stood then. A refusal stays for half a minute, to be
    /// come back to and read, or until Guest House has been in front
    /// (refusalStands).
    func applicationDidResignActive(_ notification: Notification) {
        activations += 1
        guard !refusalStands else { return }
        window?.orderOut(nil)
        setText(usualText)
    }

    /// The one window, which VoiceOver reads: a line, then buttons.
    func makeWindow(title: String, text: NSTextField, buttons: [NSButton]) {
        let stack = NSStackView(views: [text] + buttons)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: 90 + CGFloat(buttons.count) * 40),
                              styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = title
        window.contentView = stack
        window.isReleasedWhenClosed = false
        window.center()
        self.window = window
        status = text
        usualText = text.stringValue
    }

    /// This app became active. Handed over to Guest House only as far as it
    /// can be told that the person switched here (tenth audit #5.5, #3.7):
    /// not while it quits, not while Guest House is being asked or has just
    /// answered, not in the moment Guest House itself opened it, not while
    /// its window shows a refusal under half a minute old that still holds
    /// (refusalStands), and not when
    /// another app has just hidden or quit, which is macOS choosing the next
    /// app in line. That last is looked at a fifth of a second later, as the
    /// word of it can come after the activation. When it isn't handed over,
    /// the window shows, so that VoiceOver has something to read.
    func switchedHere(_ command: String) {
        guard !quitting, !asking else { return }
        let now = Date()
        if !openedByPerson, now.timeIntervalSince(launched) < 2 {
            // Still here once the two seconds are up (2026-12-09, found by
            // the Command-Tab live test, which switched that soon): then it
            // was a person, or macOS left this app in front, and either way
            // an app in front with no window and nothing said is what #4.1
            // was. The window shows, as when another app has just left;
            // Windows is not entered on a guess.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                MainActor.assumeIsolated {
                    guard NSApp.isActive, !self.quitting, !self.asking,
                          Date().timeIntervalSince(self.lastHandOver) >= 1 else { return }
                    self.window?.makeKeyAndOrderFront(nil)
                }
            }
            return
        }
        if now.timeIntervalSince(lastHandOver) < 1 { return }
        if refusalStands {
            window?.makeKeyAndOrderFront(nil)
            return
        }
        // A refusal that no longer holds isn't read out again while Guest
        // House is asked afresh: the window says how things stood then.
        if now.timeIntervalSince(refused) < 30 {
            window?.orderOut(nil)
            setText(usualText)
        }
        activations += 1
        let mine = activations
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            MainActor.assumeIsolated {
                guard mine == self.activations, NSApp.isActive, !self.quitting, !self.asking,
                      Date().timeIntervalSince(self.lastHandOver) >= 1 else { return }
                if Date().timeIntervalSince(self.otherAppLeft) < 1.5 {
                    self.window?.makeKeyAndOrderFront(nil)
                    return
                }
                self.handOver(command, bySwitch: true)
            }
        }
    }

    /// Guest House takes the front next (macOS 14 lets an app activate only when
    /// the active one yields) and is asked to act. `bySwitch`: the person
    /// only switched here; a click in the Dock or Command-Shift-E is more.
    /// 2026-12-09, tenth audit #4.1: the window showed only for a "no", and
    /// Guest House said yes to much it then couldn't do, so this app stayed
    /// in front with no window and nothing said. Now Guest House answers
    /// once it is in Windows, or with what it has said instead ("show"),
    /// and the window shows that.
    func handOver(_ command: String, bySwitch: Bool = false) {
        guard !asking, !quitting else { return }
        asking = true
        lastHandOver = Date()
        if #available(macOS 14.0, *), let avm = info["AVMBundleID"] as? String {
            NSApp.yieldActivation(toApplicationWithBundleIdentifier: avm)
        }
        ask(command, bySwitch: bySwitch) { reply in
            self.asking = false
            self.lastHandOver = Date()
            if let why = self.refusal(reply) {
                self.showRefusal(why)
                return
            }
            let message = reply?["message"] as? String ?? ""
            guard reply?["show"] as? Bool == true, !message.isEmpty else {
                // In Windows now.
                self.window?.orderOut(nil)
                self.setText(self.usualText)
                return
            }
            self.setText(message)
            if reply?["failed"] as? Bool == true { self.noteRefused() }
            // Gone on to another app meanwhile: Guest House has said it.
            guard NSApp.isActive else { return }
            self.window?.makeKeyAndOrderFront(nil)
            if reply?["spoken"] as? Bool != true { self.announce(message) }
        }
    }

    /// Why not, when Guest House said no or didn't answer; nil for a yes.
    func refusal(_ reply: [String: Any]?) -> String? {
        guard reply?["ok"] as? Bool != true else { return nil }
        return reply?["message"] as? String ?? Self.noAnswer
    }

    /// Guest House couldn't: said, and shown in the window, at launch too
    /// (tenth audit #4.1). `comingForward`: asked from the Dock menu, with
    /// another app in front, where a window alone wouldn't be found.
    func showRefusal(_ message: String, comingForward: Bool = false) {
        setText(message)
        // Not when this app is about to come forward by itself: that isn't
        // the person switching here, and the refusal is to be read.
        noteRefused(guestHouseMayBeInFront: !comingForward)
        window?.makeKeyAndOrderFront(nil)
        if comingForward, !NSApp.isActive { NSApp.activate(ignoringOtherApps: true) }
        announce(message)
    }

    /// The window's line, and what VoiceOver reads for it (the label was
    /// set once and went on reading the first text).
    private func setText(_ message: String) {
        status?.stringValue = message
        status?.setAccessibilityLabel(message)
    }

    private func announce(_ message: String) {
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    /// One request to Guest House; Guest House opened first if it isn't answering, then
    /// asked again for up to a minute.
    func ask(_ command: String, bySwitch: Bool = false, then: @escaping ([String: Any]?) -> Void) {
        var request: [String: Any] = ["command": command,
                                      "machine": info["AVMMachineID"] as? String ?? "",
                                      "app": info["AVMAppKey"] as? String ?? "",
                                      "name": appName]
        if bySwitch { request["by"] = "switch" }
        let socketPath = info["AVMControlSocket"] as? String ?? ""
        let avm = info["AVMBundleID"] as? String ?? ""
        DispatchQueue.global(qos: .userInitiated).async {
            var reply = Self.send(request, to: socketPath)
            if reply == nil, !avm.isEmpty, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: avm) {
                let opening = NSWorkspace.OpenConfiguration()
                opening.activates = true
                NSWorkspace.shared.openApplication(at: url, configuration: opening) { _, _ in }
                for _ in 0..<60 where reply == nil {
                    Thread.sleep(forTimeInterval: 1)
                    reply = Self.send(request, to: socketPath)
                }
            }
            DispatchQueue.main.async { then(reply) }
        }
    }

    /// One JSON line to Guest House's control socket, one back (ControlServer).
    static func send(_ request: [String: Any], to path: String) -> [String: Any]? {
        guard let line = try? JSONSerialization.data(withJSONObject: request) else { return nil }
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        // Guest House quitting between the connect and the write (2026-11-09, fifth
        // audit #42): SIGPIPE killed the stand-in with nothing said, where a
        // failed write ends in "Guest House didn't answer" and Guest House being opened.
        var noSignal: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &noSignal, socklen_t(MemoryLayout<Int32>.size))
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < MemoryLayout.size(ofValue: address.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &address.sun_path) { raw in
            raw.copyBytes(from: bytes)
            raw[bytes.count] = 0
        }
        let connected = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
        }
        guard connected == 0 else { return nil }
        var limit = timeval(tv_sec: 15, tv_usec: 0)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &limit, socklen_t(MemoryLayout<timeval>.size))
        let out = line + Data([0x0A])
        _ = out.withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }
        var received = Data()
        var chunk = [UInt8](repeating: 0, count: 4096)
        while !received.contains(0x0A) {
            let n = read(fd, &chunk, chunk.count)
            if n <= 0 { break }
            received.append(contentsOf: chunk[0..<n])
        }
        return try? JSONSerialization.jsonObject(with: received.prefix { $0 != 0x0A }) as? [String: Any]
    }
}

/// A Windows app's stand-in: its window says how to type in the app, and
/// it can be kept in the Dock and Applications.
final class WindowsAppStandIn: StandIn {
    private var pinned: Bool { info["AVMPinned"] as? Bool == true }

    override func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        let text = NSTextField(wrappingLabelWithString: "\(appName) in \(machineName). Press Command-Shift-E to type in it. Control-Command-Escape brings you back to the Mac.")
        text.setAccessibilityLabel(text.stringValue)
        // A button too, for VoiceOver's VO-Space; Command-Shift-E is the key.
        let enter = NSButton(title: "Type in \(appName)", target: self, action: #selector(enterApp(_:)))
        let keep = NSButton(title: pinned ? "Remove from Dock and Applications" : "Keep in Dock and Applications",
                            target: self, action: #selector(togglePinned(_:)))
        makeWindow(title: "\(appName) in \(machineName)", text: text, buttons: [enter, keep])
        // Opened by the person, not by Guest House: open the app.
        if openedByPerson { openApp() }
    }

    /// Switched to with Command-Tab: straight into the app, as a machine's
    /// own stand-in goes straight into the machine (2026-12-01, the user's
    /// and Daniel's report: releasing Command-Tab on an app "and nothing
    /// happens"; until then it only showed this window, and Command-Shift-E
    /// was the one way in). The window shows only if Guest House couldn't,
    /// to say why; Command-Shift-E and its button stay for then.
    override func applicationDidBecomeActive(_ notification: Notification) {
        switchedHere("launch-app")
    }

    /// A click on its Dock icon while it runs.
    override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        handOver("launch-app")
        return false
    }

    /// Keep in Dock and Applications, or Remove, in this app's Dock menu
    /// (2026-12-09, tenth audit #3.4): since switching here goes straight
    /// into Windows, the window's button and the menu bar's item couldn't
    /// be reached from the keyboard. The Dock's menu opens without this app
    /// becoming active: in the Dock, on this app, VO-Shift-M or Control-click.
    override func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        let keep = NSMenuItem(title: pinned ? "Remove from Dock and Applications" : "Keep in Dock and Applications",
                              action: #selector(togglePinned(_:)), keyEquivalent: "")
        keep.target = self
        menu.addItem(keep)
        return menu
    }

    private func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Hide \(appName)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)
        let machineItem = NSMenuItem()
        let machineMenu = NSMenu(title: machineName)
        let enter = NSMenuItem(title: "Type in \(appName)", action: #selector(enterApp(_:)), keyEquivalent: "e")
        enter.keyEquivalentModifierMask = [.command, .shift]
        enter.target = self
        machineMenu.addItem(enter)
        let keep = NSMenuItem(title: pinned ? "Remove from Dock and Applications" : "Keep in Dock and Applications",
                              action: #selector(togglePinned(_:)), keyEquivalent: "")
        keep.target = self
        machineMenu.addItem(keep)
        machineItem.submenu = machineMenu
        main.addItem(machineItem)
        NSApp.mainMenu = main
    }

    @objc func enterApp(_ sender: Any?) { openApp() }

    /// The app, opened or brought forward in Windows, with the machine
    /// started and Guest House opened as needed (WindowsApps.launch).
    private func openApp() { handOver("launch-app") }

    @objc func togglePinned(_ sender: Any?) {
        // Guest House says what happened; only a refusal is said here, and
        // shown, as the Dock menu asks while another app is in front.
        ask(pinned ? "unpin-app" : "pin-app") { reply in
            if let why = self.refusal(reply) { self.showRefusal(why, comingForward: true) }
        }
    }
}

/// A running machine's own app (AVMKind = machine, 2026-10-30): switched
/// to, or clicked in the Dock, it goes straight into the machine. Its
/// window shows only if Guest House couldn't, to say why.
final class MachineStandIn: StandIn {
    override func applicationDidFinishLaunching(_ notification: Notification) {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        let enter = NSMenuItem(title: "Enter \(machineName)", action: #selector(enterMachineChosen(_:)), keyEquivalent: "e")
        enter.keyEquivalentModifierMask = [.command, .shift]
        enter.target = self
        appMenu.addItem(enter)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide \(machineName)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appItem.submenu = appMenu
        main.addItem(appItem)
        NSApp.mainMenu = main
        let text = NSTextField(wrappingLabelWithString: "\(machineName): switching here puts your keyboard into it. Control-Command-Escape brings you back to the Mac.")
        let enterButton = NSButton(title: "Enter \(machineName)", target: self, action: #selector(enterMachineChosen(_:)))
        makeWindow(title: machineName, text: text, buttons: [enterButton])
        if openedByPerson { enterMachine() }
    }

    override func applicationDidBecomeActive(_ notification: Notification) { switchedHere("enter-machine") }

    override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        enterMachine()
        return false
    }

    @objc func enterMachineChosen(_ sender: Any?) { enterMachine() }

    private func enterMachine() { handOver("enter-machine") }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate: StandIn = Bundle.main.infoDictionary?["AVMKind"] as? String == "machine" ? MachineStandIn() : WindowsAppStandIn()
app.delegate = delegate
app.run()
