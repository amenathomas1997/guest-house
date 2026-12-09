// WindowsApps.swift
// Guest House — accessible virtual machines
//
// Windows apps in the Mac's Command-Tab list (2026-10-29, the user's
// request): every app with a window open in a running Windows machine is
// in Command-Tab as an app of its own, "Microsoft Word (Amena-PC)", added
// when it opens and gone when it closes. Command-Tab to one and the app
// comes forward in Windows and the keyboard locks into the machine, where
// NVDA, JAWS or Narrator read it as usual (straight in since 2026-12-01;
// before, its Mac app's window asked for Command-Shift-E, which is still
// the key when Guest House couldn't go in and the window says why).
// Control-Command-Escape comes back to the Mac. (While locked, Guest House keeps
// Command-Tab off, so switching is always from the Mac side.)
//
// Two halves:
//   - In Windows, AVMWindowsApps.exe (Resources/windows-apps), running in
//     the signed-in user's session from the scheduled task \AVM\Windows
//     Apps. The guest agent runs as SYSTEM in session 0 and can see none
//     of the user's windows, so the helper lists the apps open
//     (C:\ProgramData\AVM\apps\running.txt) and brings one forward when
//     asked (request.txt, reply.txt). Guest House installs it, compiled in Windows
//     by .NET Framework's own compiler, and replaces it when its version
//     changes, through the agent, with no window or prompt in Windows.
//   - On the Mac, one small app per Windows app: a copy of
//     AVMWindowsApp (Contents/MacOS) in a bundle of its own, named for the
//     app and signed on this Mac, launched hidden so it's in Command-Tab
//     (and so in the Dock: macOS has no way to have one without the
//     other). It calls back through the control socket ("launch-app").
//
// Every few seconds, for each running Windows machine with the setting on
// (VMConfiguration.hasWindowsAppsInCommandTab: on, unless turned off or
// Windows has its own keyboard).
//
// Machines too (2026-10-30, the user's request, to switch between them):
// each running machine, of any kind, has an app of its own in Command-Tab,
// named for it, made from the same AVMWindowsApp program
// (AVMKind = machine). Switched to, it hands the front to Guest House, which
// brings the machine's window forward with the keyboard in it
// ("enter-machine"). It goes when the machine stops.

import AppKit
import Combine
import CryptoKit

@MainActor
final class WindowsApps: ObservableObject {
    static let shared = WindowsApps()

    /// Bumped with every change to AVMWindowsApps.cs or the install script
    /// (2: AVM Keyboard, 2026-10-29; 3: launch, for pinned apps; 4: Guest House
    /// Keyboard removed again; 5: a file per request, launches waited for
    /// apart, the task started safely before sign-in; 6: launch requests
    /// only, one look at the windows a pass, the old helper gone before the
    /// new one is compiled, 2026-10-30; 7: a list that can't be written goes
    /// to running-stuck.txt with the reason, 2026-11-07; 8: requests only
    /// from SYSTEM, a request still being written waits, the stuck file
    /// deleted at start-up, 2026-11-08; 9: requests in a folder Users can't
    /// write, launch keys checked, one helper per request, survives a
    /// missing apps folder, 2026-11-09; 10: programs launched only from
    /// Program Files, Windows or the user's own profile, 2026-11-09; 11: a
    /// list file that SYSTEM owns is still replaced, 2026-11-18; 12: the new
    /// helper compiled beside the running one and swapped in with its task
    /// off, a helper for each person signed in, a request's age by Windows'
    /// own clock, 2026-12-09, tenth audit #3.1, #3.6 and #3.8).
    static let helperVersion = "12"
    static let guestFolder = #"C:\ProgramData\AVM"#

    /// What a Mac app stands for: an app open in Windows, one kept in the
    /// Dock and Applications, or a running machine. The raw value is its
    /// part of the bundle identifier.
    private enum Kind: String {
        case app = ""
        case pinned = "pinned."
        case machine = "machine."
    }

    private struct Entry {
        let bundleID: String
        let name: String
        /// When Guest House last opened it, so one still launching isn't opened again.
        var opened = Date()

        /// Quit by the person, or crashed, though what it stands for is still
        /// open (2026-10-30 audit: it stayed out of Command-Tab until then),
        /// given the bundle identifiers running now.
        func wasQuit(running: Set<String>) -> Bool {
            Date().timeIntervalSince(opened) > 10 && !running.contains(bundleID)
        }
    }
    /// The Mac apps launched, by machine, by the helper's key for the app.
    private var entries: [UUID: [String: Entry]] = [:]
    /// The machine run (its QEMU process) whose helper is known current.
    private var helperReady: [UUID: Int] = [:]
    private var installing: Set<UUID> = []
    /// A helper that wouldn't install, by machine, and when to try again
    /// (2026-11-09, fourth audit #13): it was tried on every 3 s tick, the
    /// full folder walk and a 120 s compile, for the whole run.
    /// `script`: the install ran in Windows and failed there, which waits
    /// ten minutes. 2026-12-09, tenth audit #3.2: an agent that went quiet
    /// for one call got the same ten minutes, though nothing had been tried
    /// in Windows (2026-12-08, a Windows 22 seconds into its boot); that is
    /// tried again in 15 seconds, doubling to four minutes. Only a call that
    /// got no answer: what the agent refused waits the ten minutes
    /// (2026-12-09, review of the tenth audit's fixes; ensureHelper).
    private var installFailed: [UUID: (run: Int, retry: Date, script: Bool)] = [:]
    private static let installRetry: TimeInterval = 600
    private struct CutShort { var run: Int; var wait: TimeInterval; var since: Date }
    private var installCutShort: [UUID: CutShort] = [:]
    private static let cutShortRetry: TimeInterval = 15
    private static let longestCutShortRetry: TimeInterval = 240
    /// The install script's own time limit in Windows.
    private static let installLimit: TimeInterval = 120
    /// An install script that was started in Windows and may still be
    /// running there, by machine, and until when (2026-12-09, review of the
    /// tenth audit's fixes): Guest House lost touch with it, or stopped
    /// waiting, without seeing it end. No other install starts in that
    /// machine before then, a launch the person asked for included: a second
    /// one, 15 seconds on, deleted the program the first had just compiled
    /// in bin\new, or stopped the helper the first had just started.
    private var installMayStillRun: [UUID: (run: Int, until: Date)] = [:]
    private var timer: Timer?
    private var lastList: [UUID: String] = [:]
    private var nextStuckRead: [UUID: Date] = [:]
    private var stuckReason: [UUID: String] = [:]
    /// The helper's copy of the list while it can't write running.txt
    /// (2026-11-08, fourth audit #1): used on every pass until running.txt
    /// moves again. Before, it was used on one pass a minute and the stale
    /// running.txt on the others, so Command-Tab flipped between the two.
    private var stuckList: [UUID: String] = [:]
    /// Failures that go on are said once (2026-11-19, QuietFailureLogic.swift).
    private var quietFailures = QuietFailureTally()

    private func noteFailure(_ kind: QuietFailureTally.Kind, machine: UUID, name: String) {
        guard quietFailures.failed(kind, machine: machine) else { return }
        Announcer.shared.announce(QuietFailureTally.message(kind, machineName: name), tone: .failure)
    }

    private func noteWorking(_ kind: QuietFailureTally.Kind, machine: UUID, name: String) {
        guard quietFailures.worked(kind, machine: machine) else { return }
        Announcer.shared.announce(QuietFailureTally.recoveredMessage(kind, machineName: name), tone: .info)
    }
    private var listWait: [UUID: TimeInterval] = [:]
    private var nextListRead: [UUID: Date] = [:]
    private var ticking = false
    private var built: Set<String> = []
    private var requestNumber = 0
    /// Launches under way, by machine and app key: one at a time each.
    private var launching: Set<String> = []
    /// What a launch has come to while the Mac app that asked still waits
    /// for its answer (2026-12-09, tenth audit #4.1 and #5.4).
    private struct LaunchState { var entered = false; var word: String?; var failed = false; var done = false; var answered = false }
    private var launchStates: [String: LaunchState] = [:]
    /// The last thing said about a launch under way, for a second request.
    private var launchWords: [String: String] = [:]
    /// The last app asked for and Windows' answer, "ok" or why not, for
    /// --test-command-tab (2026-12-01).
    private(set) var lastLaunch: (key: String, answer: String)?
    /// Pinned ones looked over this run (refreshPinned).
    private var pinnedRefreshed = false
    /// Each running machine's own app, by machine ID (syncMachines).
    private var machineEntries: [String: Entry] = [:]

    private var bundlePrefix: String { (Bundle.main.bundleIdentifier ?? "com.fullcircleat.GuestHouse") + ".windowsapp." }

    /// A test job's own support folder, nil in every normal run.
    /// 2026-12-09, tenth audit #5.1: --test-command-tab starts this watch
    /// with a list of machines of its own, and the first look then took the
    /// user's own kept Windows apps for those of machines "no longer in
    /// Guest House": into the Trash, out of the Dock, and the Dock
    /// restarted. Under a test's folder the kept apps live inside that
    /// folder, the Dock is never written, and only Mac apps made in that
    /// folder are quit.
    private static var testSupportFolder: URL? {
        if let override = AVMPaths.supportDirectoryOverride { return override }
        if let test = ProcessInfo.processInfo.environment["AVM_TEST_SUPPORT_DIR"], !test.isEmpty {
            return URL(fileURLWithPath: test, isDirectory: true)
        }
        return nil
    }

    /// Whether this Guest House may quit that Mac app: in a test, only one
    /// whose bundle is in the test's own folder (tenth audit #5.1; a test
    /// run from a copy with the real identifier quit the real one's).
    private static func mayQuit(_ app: NSRunningApplication) -> Bool {
        guard let test = testSupportFolder?.resolvingSymlinksInPath().path else { return true }
        guard let bundle = app.bundleURL?.resolvingSymlinksInPath().path else { return false }
        return bundle.hasPrefix(test.hasSuffix("/") ? test : test + "/")
    }

    /// Every running app's bundle identifier, from one walk of the list.
    private static func runningBundleIDs() -> Set<String> {
        Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
    }

    func start() {
        guard timer == nil else { return }
        // A pinned one may be what opened Guest House, waiting for its answer.
        quitLeftovers(keepingPinned: true)
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in
            MainActor.assumeIsolated { WindowsApps.shared.tick() }
        }
    }

    /// Guest House quitting: every Windows app's Mac app goes too.
    func quitAll() {
        for machine in entries.keys { quitEntries(of: machine) }
        for entry in machineEntries.values { quit(entry.bundleID) }
        machineEntries = [:]
        quitLeftovers()
    }

    // MARK: Watching

    private func tick() {
        guard !ticking else { return }
        // Every running Windows machine gets the helper (so 0.4.12's Guest House
        // Keyboard is taken out of each); only those with the setting on
        // get their apps in Command-Tab.
        let machines = MachineSessions.shared.sessions.values.filter {
            $0.configuration.guestOS == .windows && $0.vmState == .running
        }
        let running = Set(machines.map { $0.configuration.id })
        let listed = Set(machines.filter { $0.configuration.hasWindowsAppsInCommandTab }.map { $0.configuration.id })
        for machine in entries.keys where !listed.contains(machine) { quitEntries(of: machine) }
        for machine in helperReady.keys where !running.contains(machine) { helperReady[machine] = nil; quietFailures.forget(machine: machine) }
        // Not carried into the next run (2026-11-09, fifth audit #25): an
        // unchanged running.txt would bring the old stuck list straight back.
        for machine in lastList.keys where !running.contains(machine) { forgetList(of: machine) }
        ticking = true
        Task {
            defer { ticking = false }
            if !pinnedRefreshed, let store = VMStore.shared, !store.configurations.isEmpty {
                pinnedRefreshed = true
                await refreshPinned(store)
            }
            await syncMachines()
            for session in machines {
                let manager = session.manager
                let id = session.configuration.id
                if helperReady[id] != manager.qemuPID {
                    guard await ensureHelper(manager, machine: id) else { continue }
                }
                guard listed.contains(id) else { continue }
                // Each read is three lines in Windows' Application log, 61 a
                // minute (2026-11-02). Every 3 s while the list moves, easing
                // to every 12 s while it doesn't.
                if let next = nextListRead[id], Date() < next { continue }
                guard var list = try? await Self.readGuestFile(manager, Self.guestFolder + #"\apps\running.txt"#) else { continue }
                let moved = list != lastList[id]
                listWait[id] = moved ? 3 : min((listWait[id] ?? 3) * 2, 12)
                lastList[id] = list
                nextListRead[id] = Date().addingTimeInterval((listWait[id] ?? 3) - 0.5)
                // A list standing still may be one the helper can't write
                // (2026-11-07: a file handle Guest House left open through the agent
                // kept Windows from replacing it for seven hours). Helper 7
                // then writes running-stuck.txt, the reason first. That list
                // is used, on every pass, until running.txt moves again; it is
                // re-read once a minute, as it changes when the apps do. A
                // stuck file whose list equals running.txt is left over from
                // an earlier session (the helper deletes it, but not a crash)
                // and is ignored.
                if moved, stuckReason[id] != nil {
                    stuckReason[id] = nil
                    stuckList[id] = nil
                    AVMLog.write("Windows apps: \(session.configuration.name) updates its list of open apps again", category: "WindowsApps")
                    noteWorking(.listStuck, machine: id, name: session.configuration.name)
                }
                if !moved, listWait[id] == 12, Date() >= (nextStuckRead[id] ?? .distantPast) {
                    nextStuckRead[id] = Date().addingTimeInterval(60)
                    // A read that failed says nothing about the file
                    // (2026-11-09, fifth audit #25): taken for a gone file, it
                    // cleared the list and Command-Tab flipped back for a minute.
                    let stuckRead: String?
                    do { stuckRead = try await Self.readGuestFile(manager, Self.guestFolder + #"\apps\running-stuck.txt"#) }
                    catch {
                        if let stuck = stuckList[id] { list = stuck }
                        await sync(machine: id, machineName: session.configuration.name, list: list)
                        continue
                    }
                    if let stuck = stuckRead,
                       stuck.hasPrefix("# "),
                       case let lines = stuck.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false),
                       lines.count == 2, String(lines[1]) != list {
                        let why = String(lines[0].dropFirst(2))
                        if why != stuckReason[id] {
                            stuckReason[id] = why
                            AVMLog.write("Windows apps: \(session.configuration.name) can't update its list of open apps (\(why)); using the copy its helper put beside it", category: "WindowsApps")
                        }
                        noteFailure(.listStuck, machine: id, name: session.configuration.name)
                        stuckList[id] = String(lines[1])
                    } else if stuckReason[id] != nil {
                        stuckReason[id] = nil
                        stuckList[id] = nil
                        AVMLog.write("Windows apps: \(session.configuration.name) updates its list of open apps again", category: "WindowsApps")
                        noteWorking(.listStuck, machine: id, name: session.configuration.name)
                    }
                }
                if let stuck = stuckList[id] { list = stuck }
                await sync(machine: id, machineName: session.configuration.name, list: list)
            }
        }
    }

    private func forgetList(of machine: UUID) {
        lastList[machine] = nil
        stuckList[machine] = nil
        stuckReason[machine] = nil
        nextStuckRead[machine] = nil
        listWait[machine] = nil
        nextListRead[machine] = nil
    }

    private func sync(machine: UUID, machineName: String, list: String) async {
        var open: [String: String] = [:]
        for line in list.split(separator: "\n") {
            // Limits (2026-11-01 audit): this list is the guest's to write,
            // and every line used to make an app on the Mac.
            guard open.count < Self.mostOpenApps else {
                AVMLog.write("Windows apps: \(machineName) listed more than \(Self.mostOpenApps) apps; the rest are left out", category: "WindowsApps")
                break
            }
            let parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
            guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty, parts[0].count <= 1024 else { continue }
            open[parts[0]] = String(parts[1].prefix(120))
        }
        // Kept apps looked at once for all the new ones, not once an app.
        var pinned: [(url: URL, info: NSDictionary)]?
        let runningIDs = Self.runningBundleIDs()
        let before = (entries[machine] ?? [:]).mapValues { $0.bundleID + "\n" + $0.name }
        await reconcile(current: { self.entries[machine] ?? [:] }, set: { self.entries[machine, default: [:]][$0] = $1 },
                        want: open, place: " in \(machineName)", running: runningIDs) { key, name in
            if pinned == nil { pinned = self.pinnedBundles() }
            return await self.launchEntry(machine: machine, machineName: machineName, key: key, name: name,
                                          pinned: pinned ?? [], running: runningIDs)
        }
        if (entries[machine] ?? [:]).mapValues({ $0.bundleID + "\n" + $0.name }) != before { publishAppsForMenu() }
        pruneBundles(machine: machine, running: Self.runningBundleIDs())
    }

    private static let mostOpenApps = 64
    private static let mostKeptBundles = 128

    /// An app that closed keeps its bundle, to open quickly next time, so a
    /// guest naming new apps forever filled the disk (2026-11-01 audit). Over
    /// the limit, the ones not open go; each is made again if it's wanted.
    /// Pinned ones live elsewhere.
    private func pruneBundles(machine: UUID, running: Set<String>) {
        guard let folder = try? AVMPaths.supportDirectory()
            .appendingPathComponent("windows-apps", isDirectory: true)
            .appendingPathComponent(machine.uuidString, isDirectory: true),
              let bundles = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil),
              bundles.count > Self.mostKeptBundles else { return }
        let inUse = Set((entries[machine] ?? [:]).values.map(\.bundleID))
        for url in bundles {
            guard let id = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist"))?["CFBundleIdentifier"] as? String,
                  !running.contains(id), !inUse.contains(id) else { continue }
            try? FileManager.default.removeItem(at: url)
            built.remove(id)
        }
    }

    /// One set of Mac apps brought in line with what they stand for, by
    /// key (2026-10-30 cleanup: the Windows apps and the machines each had
    /// a copy, and they'd drifted). One no longer wanted is quit. One quit
    /// on the Mac, or crashed, while still wanted, or whose name changed,
    /// is made again; so is one newly wanted, by `make`. Each change is
    /// made as it happens, through `set`, as pin and unpin change them too.
    private func reconcile(current: () -> [String: Entry], set: (String, Entry?) -> Void,
                           want: [String: String], place: String, running: Set<String>,
                           make: (_ key: String, _ name: String) async -> Entry?) async {
        for (key, entry) in current() {
            let quitOnTheMac = entry.wasQuit(running: running)
            guard let name = want[key], name == entry.name, !quitOnTheMac else {
                quit(entry.bundleID)
                set(key, nil)
                if want[key] == nil {
                    AVMLog.write("Windows apps: \(entry.name)\(place) is out of Command-Tab", category: "WindowsApps")
                } else if quitOnTheMac {
                    AVMLog.write("Windows apps: \(entry.name) was quit on the Mac; opening it again", category: "WindowsApps")
                }
                continue
            }
        }
        for (key, name) in want where current()[key] == nil {
            guard let entry = await make(key, name) else { continue }
            set(key, entry)
            AVMLog.write("Windows apps: \(name)\(place) is in Command-Tab", category: "WindowsApps")
        }
    }

    // MARK: The Mac apps

    /// A machine's own app has no app key.
    private func bundleID(machine: UUID, key: String, kind: Kind) -> String {
        let digest = SHA256.hash(data: Data((machine.uuidString + "\n" + key).utf8))
        return bundlePrefix + kind.rawValue + digest.prefix(6).map { String(format: "%02x", $0) }.joined()
    }

    private func launchEntry(machine: UUID, machineName: String, key: String, name: String,
                             pinned bundles: [(url: URL, info: NSDictionary)], running: Set<String>) async -> Entry? {
        let title = "\(name) (\(machineName))"
        // A pinned one opens as itself, so its Dock icon shows it's open.
        if let pinned = pinnedBundle(machine: machine, key: key, in: bundles) {
            // Opened by the person already, it stays as it is, not hidden.
            if !running.contains(pinned.bundleID) {
                openHidden(pinned.url, title: title)
            }
            return Entry(bundleID: pinned.bundleID, name: name)
        }
        let bundleID = bundleID(machine: machine, key: key, kind: .app)
        do {
            let url = try bundleURL(machine: machine, key: key, title: title)
            try await buildIfNeeded(url, bundleID: bundleID, title: title, name: name, key: key,
                                    machine: machine, machineName: machineName, kind: .app)
            openHidden(url, title: title)
            return Entry(bundleID: bundleID, name: name)
        } catch {
            AVMLog.write("Windows apps: couldn't make \(title): \(error.localizedDescription)", category: "WindowsApps")
            return nil
        }
    }

    /// Opened by Guest House, not by the person: --avm-opened, so it doesn't ask to
    /// launch the app it stands for.
    private func openHidden(_ url: URL, title: String) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.hides = true
        configuration.addsToRecentItems = false
        configuration.arguments = ["--avm-opened"]
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            if let error {
                AVMLog.write("Windows apps: \(title) didn't open: \(error.localizedDescription)", category: "WindowsApps")
            }
        }
    }

    /// Guest House's folder for them, one per machine; the file name is the name
    /// Command-Tab shows.
    private func bundleURL(machine: UUID, key: String, title: String) throws -> URL {
        let folder = try AVMPaths.supportDirectory()
            .appendingPathComponent("windows-apps", isDirectory: true)
            .appendingPathComponent(machine.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return Self.freeURL(in: folder, title: title, machine: machine, key: key)
    }

    /// A bundle's place in a folder, named for its title, "Python
    /// (Amena-PC)", or "Python (Amena-PC) 2" when another app or machine
    /// has that name there already (2026-10-30 audit: two apps Windows
    /// names alike, or two machines named alike, shared one bundle, and
    /// the second replaced the first).
    private static func freeURL(in folder: URL, title: String, machine: UUID, key: String) -> URL {
        // By scalar: by Character, "/" with a combining mark after it isn't
        // "/", and the file system still sees the slash (2026-11-01 audit).
        let cleaned = title.unicodeScalars.map { $0 == "/" || $0 == ":" || $0.value == 0 ? "-" : $0 }
        let safe = String(String.UnicodeScalarView(cleaned)).trimmingCharacters(in: .whitespaces)
        let base = safe.isEmpty ? "Windows app" : safe
        var number = 1
        while true {
            let url = folder.appendingPathComponent((number == 1 ? base : "\(base) \(number)") + ".app", isDirectory: true)
            guard FileManager.default.fileExists(atPath: url.path) else { return url }
            if let info = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")),
               info["AVMMachineID"] as? String == machine.uuidString, info["AVMAppKey"] as? String == key {
                return url
            }
            number += 1
        }
    }

    /// Made once a run, or again when its bundle is gone (a rename moves
    /// it to a new name).
    private func buildIfNeeded(_ url: URL, bundleID: String, title: String, name: String, key: String,
                               machine: UUID, machineName: String, kind: Kind) async throws {
        guard !built.contains(bundleID) || !FileManager.default.fileExists(atPath: url.path) else { return }
        try await build(url, bundleID: bundleID, title: title, name: name, key: key, machine: machine, machineName: machineName, kind: kind)
        built.insert(bundleID)
    }

    private func build(_ url: URL, bundleID: String, title: String, name: String, key: String,
                       machine: UUID, machineName: String, kind: Kind = .app) async throws {
        let fm = FileManager.default
        guard let stub = Bundle.main.url(forAuxiliaryExecutable: "AVMWindowsApp") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "AVMWindowsApp isn't in Guest House"])
        }
        try? fm.removeItem(at: url)
        let macOS = url.appendingPathComponent("Contents/MacOS", isDirectory: true)
        try fm.createDirectory(at: macOS, withIntermediateDirectories: true)
        try fm.copyItem(at: stub, to: macOS.appendingPathComponent("AVMWindowsApp"))
        let info: [String: Any] = [
            "CFBundleIdentifier": bundleID,
            "CFBundleName": title,
            "CFBundleDisplayName": title,
            "CFBundleExecutable": "AVMWindowsApp",
            "CFBundlePackageType": "APPL",
            "CFBundleShortVersionString": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1",
            "CFBundleVersion": Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1",
            "LSMinimumSystemVersion": "13.0",
            "NSHighResolutionCapable": true,
            "AVMAppName": name,
            "AVMAppKey": key,
            "AVMMachineID": machine.uuidString,
            "AVMMachineName": machineName,
            "AVMControlSocket": ControlServer.socketURL?.path ?? "",
            "AVMBundleID": Bundle.main.bundleIdentifier ?? "",
            "AVMPinned": kind == .pinned,
            "AVMKind": kind == .machine ? "machine" : "app",
        ]
        let plist = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try plist.write(to: url.appendingPathComponent("Contents/Info.plist"))
        // Signed for this Mac: the copy's signature is for Guest House's bundle.
        // Waited for without holding the main thread (2026-10-30 cleanup):
        // a tenth of a second or more a bundle, and a machine with ten apps
        // open froze Guest House, VoiceOver and all, for a second or more.
        let status: Int32 = try await withCheckedThrowingContinuation { done in
            let sign = Process()
            sign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
            sign.arguments = ["--force", "--sign", "-", url.path]
            sign.standardOutput = FileHandle.nullDevice
            sign.standardError = FileHandle.nullDevice
            sign.terminationHandler = { done.resume(returning: $0.terminationStatus) }
            do { try sign.run() } catch { done.resume(throwing: error) }
        }
        guard status == 0 else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSLocalizedDescriptionKey: "codesign failed (\(status))"])
        }
    }

    private func quit(_ bundleID: String) {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) where Self.mayQuit(app) { app.terminate() }
    }

    private func quitEntries(of machine: UUID) {
        let had = entries[machine]?.isEmpty == false
        for entry in (entries[machine] ?? [:]).values { quit(entry.bundleID) }
        entries[machine] = nil
        if had { publishAppsForMenu() }
    }

    /// From a Guest House that didn't quit cleanly.
    private func quitLeftovers(keepingPinned: Bool = false) {
        for app in NSWorkspace.shared.runningApplications where app.bundleIdentifier?.hasPrefix(bundlePrefix) == true {
            if keepingPinned, app.bundleIdentifier?.hasPrefix(bundlePrefix + Kind.pinned.rawValue) == true { continue }
            guard Self.mayQuit(app) else { continue }
            app.terminate()
        }
    }

    // MARK: Machines in Command-Tab (2026-10-30)

    /// Every running machine has its app, named for it; one quit by the
    /// person, or renamed, is made again, and a stopped one's goes.
    private func syncMachines() async {
        var want: [String: String] = [:]
        // By its saved settings: its name, and whether it's wanted there
        // (Settings, Command-Tab; on unless turned off).
        func add(_ id: UUID, _ fallback: String) {
            let saved = VMStore.shared?.configurations.first { $0.id == id }
            guard saved?.isInCommandTab ?? true else { return }
            want[id.uuidString] = saved?.name ?? fallback
        }
        for session in MachineSessions.shared.sessions.values where session.isRunningOrPaused {
            add(session.configuration.id, session.configuration.name)
        }
        if let id = MacGuestRunner.shared.runningID { add(id, "macOS") }
        await reconcile(current: { self.machineEntries }, set: { self.machineEntries[$0] = $1 },
                        want: want, place: "", running: Self.runningBundleIDs()) { key, machineName in
            guard let id = UUID(uuidString: key) else { return nil }
            let bundleID = self.bundleID(machine: id, key: "", kind: .machine)
            do {
                let url = try self.bundleURL(machine: id, key: "", title: machineName)
                try await self.buildIfNeeded(url, bundleID: bundleID, title: machineName, name: machineName, key: "",
                                             machine: id, machineName: machineName, kind: .machine)
                self.openHidden(url, title: machineName)
                return Entry(bundleID: bundleID, name: machineName)
            } catch {
                AVMLog.write("Windows apps: couldn't put \(machineName) in Command-Tab: \(error.localizedDescription)", category: "WindowsApps")
                return nil
            }
        }
    }

    // MARK: Pinned: in Applications and the Dock (2026-10-30)

    /// Where pinned ones live: the Mac's Applications folder, which
    /// Command-Shift-A opens and Launchpad and Spotlight list (2026-10-30
    /// audit: they were in the home folder's, where the user didn't find
    /// them); the home folder's when the Mac's can't be written, as on a
    /// standard account.
    /// In a test job, inside the job's own support folder instead (tenth
    /// audit #5.1, see testSupportFolder).
    static var pinnedFolder: URL {
        if let test = testSupportFolder {
            return test.appendingPathComponent("kept-windows-apps", isDirectory: true)
                .appendingPathComponent("Applications", isDirectory: true)
                .appendingPathComponent("Guest House Windows Apps", isDirectory: true)
        }
        return URL(fileURLWithPath: "/Applications/Guest House Windows Apps", isDirectory: true)
    }
    static var homePinnedFolder: URL {
        if let test = testSupportFolder {
            return test.appendingPathComponent("kept-windows-apps", isDirectory: true)
                .appendingPathComponent("Home Applications", isDirectory: true)
                .appendingPathComponent("Guest House Windows Apps", isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications", isDirectory: true)
            .appendingPathComponent("Guest House Windows Apps", isDirectory: true)
    }

    private static func folderForPinning() -> URL? {
        let fm = FileManager.default
        for folder in [pinnedFolder, homePinnedFolder] {
            if (try? fm.createDirectory(at: folder, withIntermediateDirectories: true)) != nil,
               fm.isWritableFile(atPath: folder.path) { return folder }
        }
        return nil
    }

    private func pinnedBundles() -> [(url: URL, info: NSDictionary)] {
        var found: [(url: URL, info: NSDictionary)] = []
        for folder in [Self.pinnedFolder, Self.homePinnedFolder] {
            guard let items = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { continue }
            for url in items where url.pathExtension == "app" {
                guard let info = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")),
                      info["AVMMachineID"] is String else { continue }
                found.append((url, info))
            }
        }
        return found
    }

    /// In `bundles` when they've been looked at already.
    private func pinnedBundle(machine: UUID, key: String,
                              in bundles: [(url: URL, info: NSDictionary)]? = nil) -> (url: URL, bundleID: String)? {
        for (url, info) in bundles ?? pinnedBundles() {
            guard info["AVMMachineID"] as? String == machine.uuidString, info["AVMAppKey"] as? String == key,
                  let id = info["CFBundleIdentifier"] as? String else { continue }
            return (url, id)
        }
        return nil
    }

    /// Once a run, at the first look (2026-10-30 audit): pinned ones made
    /// again with this Guest House's copy of the program when Guest House has changed since
    /// (they were made once, at pinning, and kept the old one for good),
    /// moved from the home folder's Applications to the Mac's when they can
    /// be, and those of a machine no longer in Guest House taken out of the Dock and
    /// moved to the Trash. One that's running is left for the next run: it
    /// may be what opened Guest House.
    private func refreshPinned(_ store: VMStore) async {
        let fm = FileManager.default
        let version = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let socket = ControlServer.socketURL?.path ?? ""
        let machines = Set(store.configurations.map(\.id))
        let canMove = Self.folderForPinning() == Self.pinnedFolder
        var moved: [String: URL] = [:]
        var removed: Set<String> = []
        let runningIDs = Self.runningBundleIDs()
        for (url, info) in pinnedBundles() {
            guard let id = info["CFBundleIdentifier"] as? String,
                  let machine = UUID(uuidString: info["AVMMachineID"] as? String ?? ""),
                  let key = info["AVMAppKey"] as? String, let name = info["AVMAppName"] as? String,
                  !runningIDs.contains(id) else { continue }
            let title = info["CFBundleName"] as? String ?? url.deletingPathExtension().lastPathComponent
            if !machines.contains(machine) {
                if (try? fm.trashItem(at: url, resultingItemURL: nil)) != nil {
                    removed.insert(id)
                    AVMLog.write("Windows apps: \(title) unpinned: its machine isn't in Guest House any more", category: "WindowsApps")
                }
                continue
            }
            var place = url
            if canMove, url.deletingLastPathComponent().standardizedFileURL == Self.homePinnedFolder.standardizedFileURL {
                let target = Self.freeURL(in: Self.pinnedFolder, title: title, machine: machine, key: key)
                do {
                    try fm.moveItem(at: url, to: target)
                    place = target
                    moved[id] = target
                    AVMLog.write("Windows apps: \(title) moved to \(target.path)", category: "WindowsApps")
                } catch {
                    AVMLog.write("Windows apps: couldn't move \(title) to Applications: \(error.localizedDescription)", category: "WindowsApps")
                }
            }
            guard info["CFBundleVersion"] as? String != version || info["AVMControlSocket"] as? String != socket else { continue }
            do {
                try await build(place, bundleID: id, title: title, name: name, key: key, machine: machine,
                                machineName: info["AVMMachineName"] as? String ?? "", kind: .pinned)
                built.insert(id)
                AVMLog.write("Windows apps: \(title) made again for this Guest House", category: "WindowsApps")
            } catch {
                AVMLog.write("Windows apps: couldn't make \(title) again: \(error.localizedDescription)", category: "WindowsApps")
            }
        }
        if !moved.isEmpty || !removed.isEmpty { Self.updateDock(moved: moved, removed: removed) }
        if let left = try? fm.contentsOfDirectory(atPath: Self.homePinnedFolder.path), !left.contains(where: { !$0.hasPrefix(".") }) {
            try? fm.removeItem(at: Self.homePinnedFolder)
        }
        publishAppsForMenu()
    }

    /// Keep in Dock and Applications.
    func pin(machine: UUID, appKey: String, name: String) async -> (ok: Bool, message: String) {
        let result = await keep(machine: machine, appKey: appKey, name: name)
        return (result.ok, result.message)
    }

    /// `said`: Guest House has spoken the message itself.
    private func keep(machine: UUID, appKey: String, name: String) async -> (ok: Bool, message: String, said: Bool) {
        guard let config = VMStore.shared?.configurations.first(where: { $0.id == machine }) else {
            return (false, "That machine isn't in Guest House any more.", false)
        }
        let title = "\(name) (\(config.name))"
        if pinnedBundle(machine: machine, key: appKey) != nil {
            return (true, "\(title) is in your Dock and Applications already.", false)
        }
        let id = bundleID(machine: machine, key: appKey, kind: .pinned)
        guard let folder = Self.folderForPinning() else {
            return (false, "Guest House couldn't keep \(title): it can't write to Applications. Next: check that your account may add apps to the Applications folder.", false)
        }
        do {
            let url = Self.freeURL(in: folder, title: title, machine: machine, key: appKey)
            try await build(url, bundleID: id, title: title, name: name, key: appKey, machine: machine, machineName: config.name, kind: .pinned)
            built.insert(id)
            Self.addToDock(url, title: title, bundleID: id)
            // The pinned one stands for the app from now on.
            if let entry = entries[machine]?[appKey] {
                quit(entry.bundleID)
                openHidden(url, title: title)
                entries[machine]?[appKey] = Entry(bundleID: id, name: name)
            }
            publishAppsForMenu()
            AVMLog.write("Windows apps: \(title) pinned (Dock and \(url.path))", category: "WindowsApps")
            let line = folder == Self.pinnedFolder
                ? "\(title) is in your Dock, and in Applications, in the Guest House Windows Apps folder."
                : "\(title) is in your Dock, and in the Applications folder in your home folder, in Guest House Windows Apps."
            Announcer.shared.announce(line, tone: .success)
            return (true, line, true)
        } catch {
            return (false, "Guest House couldn't keep \(title): \(error.localizedDescription)", false)
        }
    }

    /// Remove from Dock and Applications. The bundle goes to the Trash.
    func unpin(machine: UUID, appKey: String) -> (ok: Bool, message: String) {
        let result = keepNoLonger(machine: machine, appKey: appKey)
        return (result.ok, result.message)
    }

    private func keepNoLonger(machine: UUID, appKey: String) -> (ok: Bool, message: String, said: Bool) {
        guard let pinned = pinnedBundle(machine: machine, key: appKey) else { return (true, "It isn't pinned.", false) }
        let title = pinned.url.deletingPathExtension().lastPathComponent
        Self.removeFromDock(pinned.url, bundleID: pinned.bundleID)
        quit(pinned.bundleID)
        do {
            try FileManager.default.trashItem(at: pinned.url, resultingItemURL: nil)
        } catch {
            return (false, "Guest House couldn't remove \(title): \(error.localizedDescription)", false)
        }
        // While the app is open, a temporary one stands for it again.
        entries[machine]?[appKey] = nil
        publishAppsForMenu()
        AVMLog.write("Windows apps: \(title) unpinned", category: "WindowsApps")
        let line = "\(title) is out of your Dock and Applications."
        Announcer.shared.announce(line, tone: .info)
        return (true, line, true)
    }

    // MARK: Keep in Dock, from Guest House's own menu (2026-12-09)

    /// One line of Guest House's menu Windows Apps in the Dock: an app open
    /// in a running Windows machine, or one kept earlier.
    /// 2026-12-09, tenth audit #3.4: since 0.4.63 switching to a Windows
    /// app's Mac app goes straight into Windows, so its window and its menu
    /// bar, the only two places with Keep in Dock and Applications, could
    /// no longer be reached from the keyboard. The command now has two
    /// homes that need neither: the Mac app's Dock menu (AVMWindowsApp), and
    /// this list for Guest House's own Virtual Machine menu
    /// (WindowsAppsInDockMenu, in BackgroundMode.swift with the other menu).
    nonisolated struct MenuApp: Identifiable, Equatable, Sendable {
        let machine: UUID
        let key: String
        let name: String
        /// "Microsoft Word (Amena-PC)", as Command-Tab and the Dock have it.
        let title: String
        let kept: Bool
        var id: String { machine.uuidString + "\n" + key }
    }

    @Published private(set) var appsForMenu: [MenuApp] = []

    /// The list made again: when an app opens or closes, and when one is
    /// kept or no longer kept.
    private func publishAppsForMenu() {
        let pinned = pinnedBundles()
        func isKept(_ machine: UUID, _ key: String) -> Bool {
            pinned.contains { $0.info["AVMMachineID"] as? String == machine.uuidString && $0.info["AVMAppKey"] as? String == key }
        }
        var apps: [MenuApp] = []
        var listed = Set<String>()
        for (machine, open) in entries {
            let machineName = VMStore.shared?.configurations.first { $0.id == machine }?.name
                ?? MachineSessions.shared.session(for: machine)?.configuration.name ?? "Windows"
            for (key, entry) in open {
                let app = MenuApp(machine: machine, key: key, name: entry.name, title: "\(entry.name) (\(machineName))", kept: isKept(machine, key))
                if listed.insert(app.id).inserted { apps.append(app) }
            }
        }
        // Kept ones that aren't open now, so that they can be removed from here too.
        for (url, info) in pinned {
            guard let machine = UUID(uuidString: info["AVMMachineID"] as? String ?? ""), let key = info["AVMAppKey"] as? String else { continue }
            let title = info["CFBundleName"] as? String ?? url.deletingPathExtension().lastPathComponent
            let app = MenuApp(machine: machine, key: key, name: info["AVMAppName"] as? String ?? title, title: title, kept: true)
            if listed.insert(app.id).inserted { apps.append(app) }
        }
        apps.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        if apps != appsForMenu { appsForMenu = apps }
    }

    /// The menu item for one app was chosen: kept, or no longer kept. What
    /// happened is spoken either way, as nothing else is on screen to say it.
    func toggleKept(_ app: MenuApp) {
        Task {
            let result: (ok: Bool, message: String, said: Bool)
            if app.kept {
                result = keepNoLonger(machine: app.machine, appKey: app.key)
            } else {
                result = await keep(machine: app.machine, appKey: app.key, name: app.name)
            }
            if !result.ok {
                Announcer.shared.announce(result.message, tone: .failure)
            } else if !result.said {
                Announcer.shared.announce(app.kept ? "\(app.title) isn't in your Dock or Applications any more." : result.message, tone: .info)
            }
            publishAppsForMenu()
        }
    }

    /// The Dock's own list (com.apple.dock persistent-apps), then the Dock
    /// restarted to read it, as the Dock's Keep in Dock does it.
    private static func addToDock(_ url: URL, title: String, bundleID: String) {
        var apps = dockApps()
        guard !apps.contains(where: { dockTile($0, is: url, bundleID: bundleID) }) else { return }
        apps.append(["tile-type": "file-tile",
                     "tile-data": ["file-label": title, "bundle-identifier": bundleID,
                                   "file-data": ["_CFURLString": url.absoluteString, "_CFURLStringType": 15]]])
        setDockApps(apps)
    }

    private static func removeFromDock(_ url: URL, bundleID: String) {
        let apps = dockApps()
        let kept = apps.filter { !dockTile($0, is: url, bundleID: bundleID) }
        if kept.count != apps.count { setDockApps(kept) }
    }

    /// Tiles pointed at a pinned one's new place, or taken out, with one
    /// restart of the Dock.
    private static func updateDock(moved: [String: URL], removed: Set<String>) {
        var changed = false
        let apps = dockApps().compactMap { tile -> [String: Any]? in
            guard var data = tile["tile-data"] as? [String: Any], let id = data["bundle-identifier"] as? String else { return tile }
            if removed.contains(id) { changed = true; return nil }
            guard let url = moved[id] else { return tile }
            var file = data["file-data"] as? [String: Any] ?? [:]
            file["_CFURLString"] = url.absoluteString
            file["_CFURLStringType"] = 15
            data["file-data"] = file
            var updated = tile
            updated["tile-data"] = data
            changed = true
            return updated
        }
        if changed { setDockApps(apps) }
    }

    // fork-only
    /// After the app's rename (2026-11-12, FromAVM.swift): the Dock still
    /// points at AVM.app and at the kept apps' old folder. Nothing is
    /// written, and the Dock isn't restarted, when every tile is right.
    static func repointDockAfterRename(from oldAppID: String) {
        var moved: [String: URL] = [:]
        for (url, info) in shared.pinnedBundles() {
            if let id = info["CFBundleIdentifier"] as? String { moved[id] = url }
        }
        var changed = false
        let apps = dockApps().map { tile -> [String: Any] in
            guard var data = tile["tile-data"] as? [String: Any], let id = data["bundle-identifier"] as? String else { return tile }
            let url: URL
            if id == oldAppID {
                url = Bundle.main.bundleURL
                data["bundle-identifier"] = Bundle.main.bundleIdentifier ?? id
                data["file-label"] = "Guest House"
            } else if let place = moved[id] {
                url = place
            } else {
                return tile
            }
            var file = data["file-data"] as? [String: Any] ?? [:]
            guard id == oldAppID || file["_CFURLString"] as? String != url.absoluteString else { return tile }
            file["_CFURLString"] = url.absoluteString
            file["_CFURLStringType"] = 15
            data["file-data"] = file
            var updated = tile
            updated["tile-data"] = data
            changed = true
            return updated
        }
        if changed {
            setDockApps(apps)
            AVMLog.write("Guest House: from AVM — the Dock's tiles point at Guest House and its kept Windows apps", category: "WindowsApps")
        }
    }
    // /fork-only

    private static func dockApps() -> [[String: Any]] {
        CFPreferencesCopyAppValue("persistent-apps" as CFString, "com.apple.dock" as CFString) as? [[String: Any]] ?? []
    }

    private static func dockTile(_ tile: [String: Any], is url: URL, bundleID: String) -> Bool {
        let data = tile["tile-data"] as? [String: Any]
        if data?["bundle-identifier"] as? String == bundleID { return true }
        return ((data?["file-data"] as? [String: Any])?["_CFURLString"] as? String) == url.absoluteString
    }

    private static func setDockApps(_ apps: [[String: Any]]) {
        // Never from a test job (2026-12-09, tenth audit #5.1): its machines
        // and kept apps aren't the user's, and the Dock is.
        guard testSupportFolder == nil else {
            AVMLog.write("Windows apps: a test run; the Dock is left as it is", category: "WindowsApps")
            return
        }
        CFPreferencesSetAppValue("persistent-apps" as CFString, apps as CFArray, "com.apple.dock" as CFString)
        CFPreferencesAppSynchronize("com.apple.dock" as CFString)
        let dock = Process()
        dock.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        dock.arguments = ["Dock"]
        try? dock.run()
    }

    // MARK: Opening an app from its Mac app (2026-10-30)

    /// What Guest House answers the Mac app that asked for its Windows app.
    /// `ok` false: refused, and the Mac app says `message` and shows its
    /// window. `show`: Guest House hasn't gone into Windows yet, and the Mac
    /// app shows `message` in its window if the person is still there;
    /// `spoken`: Guest House has said it already; `failed`: it won't open.
    nonisolated struct LaunchAnswer: Sendable {
        var ok: Bool
        var message = ""
        var show = false
        var spoken = false
        var failed = false
    }

    /// Its Mac app was opened, by a click in the Dock or Applications, or
    /// Command-Shift-E in it, or switched to with Command-Tab (`bySwitch`):
    /// the machine started if it isn't running (its keyboard in it, to sign
    /// in), then, once Windows is signed in, the app opened or brought
    /// forward, and entered.
    /// 2026-12-09, tenth audit #4.1 and #5.4: it answered "ok" at once
    /// whatever the machine's state, so the Mac app, which shows its window
    /// only for a "no", was left in front with no window and nothing said,
    /// for minutes or for good, while its machine was shutting down, paused,
    /// starting or at Windows' sign-in screen. Now a machine that can't take
    /// it is refused with the reason, and otherwise the answer waits, up to
    /// eight seconds, for one of: Guest House went into Windows, or it has
    /// said why not yet. What was said goes back for the Mac app's window.
    /// #5.5: a switch alone no longer starts a machine that is shut down.
    /// #4.8: nor does anything go ahead under a question in Guest House.
    func launch(machine: UUID, appKey: String, name: String, bySwitch: Bool = false) async -> LaunchAnswer {
        guard let config = VMStore.shared?.configurations.first(where: { $0.id == machine }) else {
            return LaunchAnswer(ok: false, message: "That machine isn't in Guest House any more.")
        }
        let job = machine.uuidString + "\n" + appKey
        guard !launching.contains(job) else {
            return LaunchAnswer(ok: true, message: launchWords[job] ?? "\(name) is opening already.", show: true)
        }
        if MachineSessions.questionIsOpen {
            NSApp.activate(ignoringOtherApps: true)
            return LaunchAnswer(ok: false, message: "Guest House is asking a question. Next: answer it, then switch to \(name) again.")
        }
        var startedHere = false
        if let session = MachineSessions.shared.session(for: machine) {
            switch session.vmState {
            case .stopping:
                return LaunchAnswer(ok: false, message: "\(config.name) is shutting down. Next: wait until it has shut down, then open \(name) again.")
            case .paused:
                return LaunchAnswer(ok: false, message: "\(config.name) is paused. Next: resume it from the Virtual Machines list, then open \(name) again.")
            default:
                break
            }
        } else {
            if config.isATemplate { return LaunchAnswer(ok: false, message: "\(config.name) is a template, so it can't be started. Next: choose New Machine from Template in its row in the Virtual Machines list.") }
            if let busy = MachineArchiveController.shared.busyMessage(for: config) { return LaunchAnswer(ok: false, message: busy) }
            if bySwitch {
                return LaunchAnswer(ok: false, message: "\(config.name) is shut down. Next: press Command-Shift-E here to start it and open \(name).")
            }
            BackgroundMode.shared.comeForward(announce: false)
            _ = MachineSessions.shared.start(config, vmStore: VMStore.shared, focusLock: FocusLockManager.shared, takesKeyboard: true)
            startedHere = true
        }
        launching.insert(job)
        launchStates[job] = LaunchState()
        if startedHere {
            tell(job, "Starting \(config.name) for \(name). Sign in to Windows when it asks, and \(name) opens.", .info)
        }
        Task {
            await finishLaunch(machine: machine, machineName: config.name, appKey: appKey, name: name, job: job, startedHere: startedHere)
            launching.remove(job)
            launchWords[job] = nil
            launchStates[job]?.done = true
            if launchStates[job]?.answered == true { launchStates[job] = nil }
        }
        // The answer: in Windows, or what was said instead. An app that is
        // open already is in front in well under a second.
        let asked = Date()
        var answer = LaunchAnswer(ok: true, message: "\(name) isn't open yet. Guest House is still working on it.", show: true)
        while Date().timeIntervalSince(asked) < 8 {
            guard let state = launchStates[job] else { answer = LaunchAnswer(ok: true); break }
            if state.entered { answer = LaunchAnswer(ok: true); break }
            if let word = state.word {
                answer = LaunchAnswer(ok: true, message: word, show: true, spoken: true, failed: state.failed)
                break
            }
            if state.done { answer = LaunchAnswer(ok: true); break }
            try? await Task.sleep(for: .milliseconds(100))
        }
        launchStates[job]?.answered = true
        if launchStates[job]?.done == true { launchStates[job] = nil }
        return answer
    }

    /// Something to tell the person about a launch: said by Guest House, and
    /// kept for the window of the Mac app that asked while it still waits
    /// for its answer.
    private func tell(_ job: String, _ message: String, _ tone: Announcer.Tone, failed: Bool = false) {
        launchWords[job] = message
        if launchStates[job]?.answered == false {
            launchStates[job]?.word = message
            launchStates[job]?.failed = failed
        }
        Announcer.shared.announce(message, tone: tone)
    }

    /// True when the person has gone on to another Mac app: neither Guest
    /// House nor one of its Windows apps' Mac apps is in front.
    private var personIsElsewhere: Bool {
        if NSApp.isActive { return false }
        guard let front = NSWorkspace.shared.frontmostApplication else { return false }
        if front.processIdentifier == ProcessInfo.processInfo.processIdentifier { return false }
        return front.bundleIdentifier?.hasPrefix(bundlePrefix) != true
    }

    private func finishLaunch(machine: UUID, machineName: String, appKey: String, name: String, job: String, startedHere: Bool) async {
        let started = Date()
        func session() -> VMSession? { MachineSessions.shared.session(for: machine) }
        // Why the machine can't take it any more. Said, every time
        // (2026-12-09, tenth audit #4.1: these returns were silent).
        func stopped(_ state: VMRuntimeState?) -> String {
            state == .stopping
                ? "\(name) didn't open: \(machineName) is shutting down. Next: wait until it has shut down, then open \(name) again."
                : "\(name) didn't open: \(machineName) isn't running any more. Next: start \(machineName), then open \(name) again."
        }
        // Running, with the agent and the helper, within five minutes.
        // What it is waiting for is said once; a start made here has said so.
        var saidWaiting = startedHere
        var triedAtOnce = false
        while Date().timeIntervalSince(started) < 300 {
            guard let s = session(), s.vmState != .stopping else {
                tell(job, stopped(session()?.vmState), .failure, failed: true)
                return
            }
            if case .error = s.vmState {
                tell(job, "\(name) didn't open: \(machineName) didn't start. Next: find \(machineName) in the Virtual Machines list for the reason, then open \(name) again.", .failure, failed: true)
                return
            }
            let pid = s.manager.qemuPID
            if s.vmState == .running, helperReady[machine] == pid { break }
            if s.vmState == .running {
                // The first look doesn't wait out a back-off (tenth audit
                // #3.2): this is the person asking, not the 3-second watch.
                _ = await ensureHelper(s.manager, machine: machine, ignoringBackOff: !triedAtOnce)
                triedAtOnce = true
                if helperReady[machine] == pid { continue }
                // The install ran in Windows and failed, and isn't tried
                // again before this launch gives up: said now, not after
                // five minutes of "wasn't ready in time" (tenth audit #3.2).
                if let failed = installFailed[machine], failed.script, failed.run == pid, failed.retry > started.addingTimeInterval(300) {
                    tell(job, "\(name) didn't open: Guest House couldn't set up its helper in \(machineName)'s Windows. Next: enter \(machineName) and open \(name) from its Start menu. If this goes on, choose Help, then Report a Problem, to send the details.", .failure, failed: true)
                    return
                }
            }
            if !saidWaiting {
                saidWaiting = true
                switch session()?.vmState {
                case .paused?:
                    tell(job, "\(machineName) is paused. \(name) opens once you resume it from the Virtual Machines list.", .info)
                case .running?:
                    tell(job, "\(machineName) isn't ready for \(name) yet. \(name) opens once Windows has started and you're signed in.", .info)
                default:
                    tell(job, "\(machineName) is still starting. \(name) opens once it has started and you're signed in to Windows.", .info)
                }
            }
            try? await Task.sleep(for: .seconds(2))
        }
        guard let s = session(), s.vmState == .running, helperReady[machine] == s.manager.qemuPID else {
            let state = session()?.vmState
            if state == nil || state == .stopping {
                tell(job, stopped(state), .failure, failed: true)
            } else if state == .paused {
                tell(job, "\(name) didn't open: \(machineName) is paused. Next: resume it from the Virtual Machines list, then open \(name) again.", .failure, failed: true)
            } else {
                tell(job, "\(name) didn't open: \(machineName) wasn't ready in time. Next: wait until \(machineName) has started and you're signed in to Windows, then open \(name) again.", .failure, failed: true)
            }
            return
        }
        let manager = s.manager
        requestNumber += 1
        // Not guessable (2026-11-09, third audit of the day #11): replies land
        // in apps, which any account in the machine can write, and a counter
        // and the time let another account write the reply first.
        let id = "\(requestNumber)-\(UUID().uuidString.prefix(8))"
        // A file each (2026-10-30 audit): one request.txt for all let a
        // second request, another app opened meanwhile, overwrite this one.
        let replyPath = Self.guestFolder + #"\apps\reply-"# + id + ".txt"
        do {
            try await Self.writeGuestFile(manager, Self.guestFolder + #"\requests\request-"# + id + ".txt",
                                          "\(id)\tlaunch\t\(appKey)\t\(Int(Date().timeIntervalSince1970))\n")
        } catch {
            tell(job, "\(name) didn't open. Reason: \(error.localizedDescription) Next: make sure \(machineName) has finished starting, then open \(name) again.", .failure, failed: true)
            return
        }
        // The helper answers once Windows is signed in: ten minutes for
        // that, and its 90 seconds for a slow app's window. Looked for
        // often at first, as an app that is open already is answered in a
        // moment.
        let asked = Date()
        var saidWhyNotYet = false
        var pausedLooks = 0
        while Date().timeIntervalSince(asked) < 720 {
            let pause: Duration = Date().timeIntervalSince(asked) < 30 && pausedLooks == 0 ? .milliseconds(250) : .seconds(1)
            try? await Task.sleep(for: pause)
            guard let now = session(), now.vmState == .running || now.vmState == .paused else {
                tell(job, stopped(session()?.vmState), .failure, failed: true)
                return
            }
            // Paused, by the Mac going to sleep or by the person: nothing
            // answers until it's resumed. Said if it lasts (tenth audit
            // #4.1: this ended the launch with nothing said).
            if now.vmState == .paused {
                pausedLooks += 1
                if pausedLooks == 15 {
                    tell(job, "\(machineName) is paused, so \(name) can't open yet. Next: resume \(machineName) from the Virtual Machines list.", .info)
                }
                continue
            }
            pausedLooks = 0
            guard let reply = try? await Self.readGuestFile(manager, replyPath) else {
                // No answer after five seconds: the helper isn't running,
                // as no one is signed in, or the app is slow to open. Not
                // after a start made here, which said to sign in.
                if !saidWhyNotYet, !startedHere, Date().timeIntervalSince(asked) >= 5 {
                    saidWhyNotYet = true
                    let tasks = (try? await manager.agentRun("tasklist.exe", ["/fo", "csv", "/nh"], limit: .seconds(20)))?.lowercased()
                    if let tasks, !tasks.contains("explorer.exe") {
                        tell(job, FocusLockManager.shared?.holdsKeyboard(for: machine) == true
                             ? "Windows in \(machineName) is waiting for you to sign in. \(name) opens once you have."
                             : "Windows in \(machineName) is waiting for you to sign in. Next: switch to Guest House, press Command-Shift-E to enter \(machineName), and sign in. \(name) opens once you have.", .info)
                    } else {
                        tell(job, "\(name) is still opening in \(machineName).", .info)
                    }
                }
                continue
            }
            let parts = reply.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\t", maxSplits: 2).map(String.init)
            guard parts.first == id else { continue }
            lastLaunch = (appKey, parts.count > 1 && parts[1] == "ok" ? "ok" : (parts.count > 2 ? parts[2] : "failed"))
            if parts.count > 1, parts[1] == "ok" {
                // 2026-12-09, tenth audit #4.2: this entered whenever
                // Windows' answer came, up to 17 minutes after the click,
                // over whatever Mac app the person had gone on to, and the
                // rest of what they were typing went into Windows, after
                // Guest House had said "Your keyboard stays where it is".
                if personIsElsewhere {
                    AVMLog.write("Windows apps: \(name) open in \(machineName); another Mac app is in front, so not entered", category: "WindowsApps")
                    tell(job, "\(name) is open in \(machineName). Your keyboard stays where it is. Next: switch to Guest House and press Command-Shift-E to type in \(name).", .info)
                    return
                }
                // #4.8: nor under a question or a sheet in Guest House, which
                // would take every key while the lock said "Entering".
                if MachineSessions.questionIsOpen {
                    AVMLog.write("Windows apps: \(name) open in \(machineName); Guest House is asking a question, so not entered", category: "WindowsApps")
                    tell(job, "\(name) is open in \(machineName), and Guest House is asking a question. Next: answer it, then press Command-Shift-E to type in \(name).", .info)
                    return
                }
                AVMLog.write("Windows apps: \(name) open and in front in \(machineName); entering", category: "WindowsApps")
                launchStates[job]?.entered = true
                BackgroundMode.shared.comeForward(announce: false)
                MachineSessions.shared.enter(machine)
            } else {
                let why = parts.count > 2 ? String(parts[2].prefix(300)) : "it didn't open"
                AVMLog.write("Windows apps: \(name) didn't open in \(machineName): \(why)", category: "WindowsApps")
                tell(job, "\(name) didn't open in Windows: \(Self.spokenReason(why)). Next: enter \(machineName) and look for \(name) there.", .failure, failed: true)
            }
            return
        }
        tell(job, "\(name) didn't open: Windows wasn't signed in within ten minutes. Next: open it again once you're signed in.", .info, failed: true)
    }

    // MARK: The helper in Windows

    /// `ignoringBackOff`: a launch the person asked for tries now.
    func ensureHelper(_ manager: VMManager, machine: UUID, ignoringBackOff: Bool = false) async -> Bool {
        guard !installing.contains(machine) else { return false }
        installing.insert(machine)
        defer { installing.remove(machine) }
        guard manager.guestAgentSocketPath != nil else { return false }
        // 2026-12-09, tenth audit #3.3: `try?` took three things for "not
        // installed": the file is missing, the agent didn't answer, and the
        // read failed. While Windows boots the read times out, and a
        // current helper was then stopped, compiled again and registered
        // again at the busiest moment of the boot. Now only an agent that
        // answered goes on: with other contents, or with its own error (no
        // such file; or one nobody can read, which the lockdown below
        // mends, 2026-11-18). No answer: the next look asks again.
        let version: String?
        do {
            version = try await Self.readGuestFile(manager, Self.guestFolder + #"\bin\version.txt"#)
        } catch AVMError.qmpCommandFailed(_, _) {
            version = nil
        } catch {
            return false
        }
        if version?.trimmingCharacters(in: .whitespacesAndNewlines) == Self.helperVersion {
            helperReady[machine] = manager.qemuPID
            installFailed[machine] = nil
            installCutShort[machine] = nil
            noteWorking(.helperInstall, machine: machine, name: manager.machineName)
            return true
        }
        // After the version: an install that went on by itself and finished
        // has written it, and is taken at once.
        if let busy = installMayStillRun[machine], busy.run == manager.qemuPID, Date() < busy.until { return false }
        if !ignoringBackOff, let failed = installFailed[machine], failed.run == manager.qemuPID, Date() < failed.retry { return false }
        guard let source = Bundle.main.url(forResource: "AVMWindowsApps", withExtension: "cs"),
              let code = try? String(contentsOf: source, encoding: .utf8) else {
            AVMLog.write("Windows apps: AVMWindowsApps.cs isn't in Guest House", category: "WindowsApps")
            return false
        }
        // The script ran in Windows and failed there: ten minutes.
        func scriptFailed(_ why: String) {
            AVMLog.write("Windows apps: the helper didn't install: \(why); trying again in \(Int(Self.installRetry / 60)) minutes or at the next start", category: "WindowsApps")
            installFailed[machine] = (manager.qemuPID, Date().addingTimeInterval(Self.installRetry), true)
            installCutShort[machine] = nil
            noteFailure(.helperInstall, machine: machine, name: manager.machineName)
        }
        // When the install script was sent to Windows, once it has been.
        var installBegan: Date?
        // An error after that says nothing of whether the script ended:
        // it has the rest of its own limit, at least (installMayStillRun).
        func installMayGoOn(since began: Date?, forAtLeast more: TimeInterval = 0) {
            guard let began else { return }
            let until = max(began.addingTimeInterval(Self.installLimit), Date().addingTimeInterval(more))
            installMayStillRun[machine] = (manager.qemuPID, until)
        }
        do {
            // Its output is read (2026-12-09, tenth audit #3.1): it was
            // thrown away, and folders that couldn't be made were found out
            // only by the compiler.
            let prepared = try await manager.agentRun("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", Self.prepareScript], limit: .seconds(60))
            guard prepared.contains("AVM-PREPARED") else {
                scriptFailed("its folders couldn't be made ready: \(prepared.suffix(600))")
                return false
            }
            try await Self.writeGuestFile(manager, Self.guestFolder + #"\bin\AVMWindowsApps.cs"#, code)
            installBegan = Date()
            let output = try await manager.agentRun("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", Self.installScript], limit: .seconds(Self.installLimit))
            // It ended, well or badly, and was seen to.
            installMayStillRun[machine] = nil
            guard output.contains("AVM-INSTALLED") else {
                scriptFailed(String(output.prefix(600)))
                return false
            }
            installFailed[machine] = nil
            installCutShort[machine] = nil
            noteWorking(.helperInstall, machine: machine, name: manager.machineName)
            AVMLog.write("Windows apps: helper \(Self.helperVersion) installed in \(manager.machineName)", category: "WindowsApps")
            helperReady[machine] = manager.qemuPID
            return true
        } catch AVMError.qmpCommandFailed(let why, _) where why.hasSuffix("took too long in the guest") {
            // A script that ran out of time ran: the compile, most likely.
            // It is still running in Windows: as long again before another.
            installMayGoOn(since: installBegan, forAtLeast: Self.installLimit)
            scriptFailed(why)
            return false
        } catch AVMError.qmpCommandFailed(let why, _) {
            // 2026-12-09, review of the tenth audit's fixes: the agent
            // answered, and its answer was no (Windows wouldn't run the
            // command, or open the helper's source to write it). That is a
            // failure in Windows, with ten minutes' wait as before the
            // tenth audit. It came down to the catch below with the calls
            // that got no answer, and was tried again every four minutes
            // for the whole run, the lockdown's walk of the folder each time.
            installMayGoOn(since: installBegan)
            scriptFailed(why)
            return false
        } catch let error as CocoaError where error.code == .fileWriteUnknown {
            // The same: Windows gave no file for the helper's source, or
            // wrote only part of it (writeGuestFile's own two errors).
            scriptFailed(error.localizedDescription)
            return false
        } catch {
            // Nothing was found wrong in Windows: a call to the agent got no
            // answer, or couldn't be made (tenth audit #3.2). Soon again,
            // and spoken of only once it has gone on as long as a script
            // failure's first wait. Only these (2026-12-09, review of the
            // tenth audit's fixes); what Windows refused is caught above.
            installMayGoOn(since: installBegan)
            var cut = installCutShort[machine].flatMap { $0.run == manager.qemuPID ? $0 : nil }
                ?? CutShort(run: manager.qemuPID, wait: Self.cutShortRetry, since: Date())
            // Not while the install script it lost touch with may still run.
            var retry = Date().addingTimeInterval(cut.wait)
            if let busy = installMayStillRun[machine], busy.run == manager.qemuPID { retry = max(retry, busy.until) }
            AVMLog.write("Windows apps: the helper's install in \(manager.machineName) was cut short: \(error.localizedDescription); trying again in \(Int(retry.timeIntervalSinceNow.rounded(.up))) seconds", category: "WindowsApps")
            installFailed[machine] = (manager.qemuPID, retry, false)
            if Date().timeIntervalSince(cut.since) >= Self.installRetry {
                noteFailure(.helperInstall, machine: machine, name: manager.machineName)
            }
            cut.wait = min(cut.wait * 2, Self.longestCutShortRetry)
            installCutShort[machine] = cut
            return false
        }
    }

    /// Folders, with the apps folder writable by the signed-in user, who
    /// writes the list and the replies; the old helper stopped.
    /// C:\ProgramData\AVM owned by SYSTEM, with Users reading only
    /// (2026-11-05, second audit): ProgramData lets any user create a folder
    /// and own it, so a standard user who made Guest House's first could swap what
    /// SYSTEM then ran from it, or plant a DLL beside the helper. Applied to
    /// everything inside too, before the one folder Users may write to.
    /// Inside, by inheriting and nothing else (2026-11-18): the folder's own
    /// rule used to be written onto every file with /t, and on a file
    /// icacls dropped the inherited entries and added none, so a helper
    /// already there was left with no access for anyone, SYSTEM included.
    /// Guest House could then neither read version.txt nor write the new
    /// helper ("Access is denied"), and had stopped the old one first, so
    /// the Command-Tab list was gone until the files were made again. The
    /// reset mends files left that way, which SYSTEM still owns.
    /// That folder's own files get their write access back (2026-11-07):
    /// the reset reached them too and took it, and an existing running.txt
    /// could no longer be replaced, so the Command-Tab list stood still.
    /// Links are never followed (2026-11-08, fourth audit #2): Users can
    /// write in apps, so a junction there could have pointed this walk, run
    /// as SYSTEM, at any folder in Windows. icacls gets /L, anything with
    /// the reparse attribute under apps is removed (the link, not what it
    /// points at), and the write access goes back to the folder and the
    /// files directly in it, not to a tree. Neither folder may itself be a
    /// link (2026-11-09, fifth audit #24).
    /// requests is where Guest House's requests go (2026-11-09, fifth audit #11):
    /// the reset drops anything an account granted itself before the
    /// lockdown first ran, leaving SYSTEM and Administrators in full and
    /// Users reading; delete-child lets a helper remove a request it took.
    /// The reset goes through the folder's children by name, and leaves out
    /// sr-new-*, the folder Apply Saved Screen Reader Setup unpacks into
    /// (2026-12-09, tenth audit #3.10): a helper install whose lockdown
    /// landed between that folder being given to its user and its move into
    /// the user's profile reset it to this folder's rules, Users reading
    /// only, and NVDA could no longer save its settings. Its name can't be
    /// guessed, and nothing here ever reads a folder of that name it didn't
    /// make. /t only for folders: for a file it would look for the same
    /// name in every folder beside it.
    /// The helper's own reasons, said as they are; anything else, which a
    /// program in the guest could have written to sound like a Mac prompt,
    /// is only logged (2026-11-10, fourth audit of 2026-11-09 #21).
    nonisolated static func spokenReason(_ why: String) -> String {
        let known = ["the request was not from Guest House", "not understood", "the request was too old",
                     "Windows doesn't know that program", "it didn't open a window within 90 seconds", "it didn't open"]
        if known.contains(why) { return why }
        if why.hasPrefix("windows kept another window in front") { return "Windows kept another window in front" }
        return "something in Windows stopped it; the details are in the diagnostic log"
    }

    static let lockDownScript = #"""
        $avm = 'C:\ProgramData\AVM'
        foreach ($p in $avm, "$avm\apps", "$avm\requests") {
          $i = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
          if ($i -and ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)) { [System.IO.Directory]::Delete($p) }
        }
        New-Item -ItemType Directory -Force $avm, "$avm\apps", "$avm\requests" | Out-Null
        foreach ($p in "$avm\apps", "$avm\requests") {
          Get-ChildItem $p -Recurse -Force -Attributes ReparsePoint -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.PSIsContainer) { [System.IO.Directory]::Delete($_.FullName) } else { [System.IO.File]::Delete($_.FullName) }
          }
        }
        icacls $avm /setowner '*S-1-5-18' /t /l /c /q | Out-Null
        icacls $avm /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' /l /c /q | Out-Null
        Get-ChildItem -LiteralPath $avm -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike 'sr-new-*' } | ForEach-Object {
          if ($_.PSIsContainer) { icacls $_.FullName /reset /t /l /c /q | Out-Null } else { icacls $_.FullName /reset /l /c /q | Out-Null }
        }
        if (Test-Path "$avm\apps") {
          icacls "$avm\apps" /grant '*S-1-5-32-545:(OI)(CI)M' /l /c /q | Out-Null
          Get-ChildItem "$avm\apps" -File -Force -ErrorAction SilentlyContinue | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } | ForEach-Object { icacls $_.FullName /grant '*S-1-5-32-545:M' /l /c /q | Out-Null }
        }
        icacls "$avm\requests" /reset /t /l /c /q | Out-Null
        icacls "$avm\requests" /grant '*S-1-5-32-545:(DC)' /l /c /q | Out-Null
        """#

    /// The lockdown, the folders, and old request files gone. Its last line
    /// is AVM-PREPARED. The running helper is not touched here (2026-12-09,
    /// tenth audit #3.1): it was stopped in this script, seconds before the
    /// compiler wrote over its file, and whatever opened the program in
    /// between (its task, still armed, or a scanner) made the compile fail,
    /// with the old helper already gone.
    private static let prepareScript = lockDownScript + #"""

        $ErrorActionPreference = 'Stop'
        New-Item -ItemType Directory -Force 'C:\ProgramData\AVM\bin','C:\ProgramData\AVM\apps' | Out-Null
        icacls 'C:\ProgramData\AVM\apps' /grant '*S-1-5-32-545:(OI)(CI)M' /l | Out-Null
        Remove-Item -Force -ErrorAction SilentlyContinue 'C:\ProgramData\AVM\apps\request-*.txt'
        'AVM-PREPARED'
        """#

    /// Compiled with Windows' own .NET Framework compiler (Arm64 where
    /// there is one), then the task at sign-in, started now.
    /// 2026-12-09, tenth audit #3.1 (2026-12-08: "could not write to output
    /// file" on an install 11 seconds after another): the compiler writes
    /// to a folder of its own, bin\new, so a compile that fails leaves the
    /// running helper as it was. Only then is the task turned off and
    /// stopped, any helper still running stopped, and the new program put
    /// in the old one's place: the old one moved aside (AVMWindowsApps.old.exe)
    /// and put back if the new one can't be moved in (review of the tenth
    /// audit's fixes: delete-then-move could leave none), tried a dozen
    /// times half a second apart, stopping any helper found each time.
    /// Registering the task turns it on again; if the swap never works the
    /// old program is still there, and the old task is turned back on and
    /// started.
    /// #3.6: a helper for each person signed in (Parallel; with IgnoreNew
    /// one running helper kept the task from starting for anyone else, and
    /// the helper's own mutex already keeps it to one a session). The
    /// restart after a failure stays, for a helper that crashes; the stop
    /// goes through the task first, which isn't a failure.
    private static var installScript: String {
        #"""
        $ErrorActionPreference = 'Stop'
        $bin = 'C:\ProgramData\AVM\bin'
        $exe = "$bin\AVMWindowsApps.exe"
        $newDir = "$bin\new"
        $new = "$newDir\AVMWindowsApps.exe"
        $aside = "$bin\AVMWindowsApps.old.exe"
        $csc = @('C:\Windows\Microsoft.NET\FrameworkArm64\v4.0.30319\csc.exe', 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $csc) { 'no C# compiler'; exit 1 }
        New-Item -ItemType Directory -Force $newDir | Out-Null
        if (Test-Path -LiteralPath $new) { [System.IO.File]::Delete($new) }
        & $csc /nologo /target:winexe /platform:anycpu /optimize "/out:$new" "$bin\AVMWindowsApps.cs"
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $new)) { 'compile failed'; exit 1 }
        $task = $null
        try { $task = Get-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' -ErrorAction Stop } catch { }
        if ($task) {
          try { Disable-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' | Out-Null } catch { }
          try { Stop-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' } catch { }
        }
        $swapped = $false
        $why = ''
        for ($i = 0; $i -lt 12 -and -not $swapped; $i++) {
          $old = Get-Process AVMWindowsApps, AVMKeyboard -ErrorAction SilentlyContinue
          if ($old) {
            $old | Stop-Process -Force -ErrorAction SilentlyContinue
            $old | Wait-Process -Timeout 2 -ErrorAction SilentlyContinue
          }
          try {
            # 2026-12-09, review of the tenth audit's fixes: the task is
            # never left pointing at a program that isn't there. The old
            # one was deleted, then the new one moved in: a move that failed
            # after a delete that worked (a scanner holding the new file)
            # left no helper at all, and the task, turned back on below,
            # started nothing, with the version file still naming the old
            # helper. Now the old one is moved aside, and put back when the
            # new one can't be moved in; one left aside by a try that
            # stopped halfway is put back first. (Not File.Replace: without
            # a backup name Windows may still lose the old file when the
            # new one can't be renamed.)
            if (-not (Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $aside)) { [System.IO.File]::Move($aside, $exe) }
            if (Test-Path -LiteralPath $aside) { [System.IO.File]::Delete($aside) }
            $had = Test-Path -LiteralPath $exe
            if ($had) { [System.IO.File]::Move($exe, $aside) }
            try {
              [System.IO.File]::Move($new, $exe)
            } catch {
              if ($had) { [System.IO.File]::Move($aside, $exe) }
              throw
            }
            $swapped = $true
          } catch {
            $why = $_.Exception.Message
            Start-Sleep -Milliseconds 500
          }
        }
        if (-not $swapped) {
          if (-not (Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $aside)) {
            try { [System.IO.File]::Move($aside, $exe) } catch { }
          }
          if ($task) {
            try { Enable-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' | Out-Null } catch { }
            try { Start-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' } catch { }
          }
          "the new helper could not take the place of the old one: $why"
          exit 1
        }
        try { [System.IO.Directory]::Delete($newDir) } catch { }
        try { if (Test-Path -LiteralPath $aside) { [System.IO.File]::Delete($aside) } } catch { }
        # AVM Keyboard (0.4.12) taken out again: it didn't work in Windows.
        # The Scancode Map it may have written is left as it is.
        Remove-Item -Force -ErrorAction SilentlyContinue 'C:\ProgramData\Microsoft\Windows\Start Menu\Programs\AVM Keyboard.lnk','C:\ProgramData\AVM\bin\AVMKeyboard.exe','C:\ProgramData\AVM\bin\AVMKeyboard.cs','C:\ProgramData\AVM\bin\AVMKeyboard.manifest'
        try {
          $action = New-ScheduledTaskAction -Execute 'C:\ProgramData\AVM\bin\AVMWindowsApps.exe'
          $trigger = New-ScheduledTaskTrigger -AtLogOn
          $principal = New-ScheduledTaskPrincipal -GroupId 'S-1-5-32-545' -RunLevel Limited
          $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances Parallel -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -Hidden
          Register-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Lets Guest House on the Mac list the apps open in Windows and bring one forward.' -Force | Out-Null
        } catch {
          $why = $_.Exception.Message
          if ($task) {
            try { Enable-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' | Out-Null } catch { }
            try { Start-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' } catch { }
          }
          "the task could not be set up: $why"
          exit 1
        }
        try { Enable-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' | Out-Null } catch { }
        # At the sign-in screen there's no one to run it for, and Windows
        # refuses (2026-10-30 audit); it starts at sign-in anyway.
        try { Start-ScheduledTask -TaskPath '\AVM\' -TaskName 'Windows Apps' } catch { }
        Set-Content -Path 'C:\ProgramData\AVM\bin\version.txt' -Value '\#(helperVersion)' -Encoding ASCII
        'AVM-INSTALLED'
        """#
    }

    // MARK: Files in Windows, through the agent

    nonisolated static func readGuestFile(_ manager: VMManager, _ path: String) async throws -> String? {
        guard let handle = try await manager.openGuestFile(path, mode: "rb") else { return nil }
        // A failed read throws, so it isn't taken for a missing file
        // (2026-11-09, fifth audit #25).
        let read: [String: Any]?
        do {
            read = try await manager.agentCall(["execute": "guest-file-read", "arguments": ["handle": handle, "count": 262_144]]) as? [String: Any]
        } catch {
            try? await manager.closeGuestFile(handle)
            throw error
        }
        try? await manager.closeGuestFile(handle)
        guard let base64 = read?["buf-b64"] as? String, let data = Data(base64Encoded: base64) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    nonisolated static func writeGuestFile(_ manager: VMManager, _ path: String, _ text: String) async throws {
        guard let handle = try await manager.openGuestFile(path, mode: "wb") else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSLocalizedDescriptionKey: "Windows couldn't make \(path)"])
        }
        // Closed on every path, and a short write is a failure (2026-11-09,
        // fourth audit #25): a truncated helper source or request was
        // taken for a good one.
        let data = Data(text.utf8)
        let reply: Any?
        do {
            reply = try await manager.agentCall(["execute": "guest-file-write", "arguments": ["handle": handle, "buf-b64": data.base64EncodedString()]])
        } catch {
            try? await manager.closeGuestFile(handle)
            throw error
        }
        try await manager.closeGuestFile(handle)
        if let count = (reply as? [String: Any])?["count"] as? Int, count != data.count {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSLocalizedDescriptionKey: "Windows wrote only \(count) of \(data.count) bytes of \(path)"])
        }
    }
}
