// SleepCoordinator.swift
// Guest House — accessible virtual machines
//
// The Mac going to sleep with a VM running (2026-10-26). Nothing in Guest House
// used to notice: the guest kept running into sleep and out of it, which
// can leave USB devices stuck and the guest's clock confused, and a VM
// could keep a Mac with its lid closed busy.
//
// Now, before the Mac sleeps, a running VM is paused, and when the Mac
// wakes it resumes and Guest House says so. A VM the user paused stays paused.
// It uses IOKit's system power notifications rather than NSWorkspace's,
// because only IOKit lets Guest House hold the sleep until the pause has gone
// through (IOAllowPowerChange), up to a few seconds; an NSWorkspace
// observer returns and the Mac sleeps whether the pause finished or not.

import AppKit
import IOKit.pwr_mgt

@MainActor
final class SleepCoordinator {
    static let shared = SleepCoordinator()

    private var rootPort: io_connect_t = 0
    private var notifyPort: IONotificationPortRef?
    /// The machines Guest House paused for sleep, so only those pauses are undone
    /// (every running machine, 2026-10-27, several at once).
    private var pausedForSleep: [VMManager] = []
    /// Between the Mac's sleep and its wake (2026-10-26, code audit): a
    /// pause that lands after the wake (QEMU slower than holdLimit) is let
    /// go at once, instead of leaving the machine paused with nothing said.
    private var asleep = false
    /// Machines left running into sleep because QEMU was busy with a
    /// snapshot (2026-11-09, fifth audit #13); only their clocks need setting.
    /// Also (2026-12-09, tenth audit #1.10) one that was shutting down, and
    /// one whose pause failed or wasn't this coordinator's: the guest's
    /// clock stopped with the Mac all the same.
    private var leftRunningForSleep: [VMManager] = []
    /// Machines whose pause landed after the wake and is being let go, and
    /// those of them the user paused meanwhile (leavePausedAtWake).
    private var lettingGo: [VMManager] = []
    private var pausedByUserToo: [VMManager] = []
    /// Machines told once that the clock couldn't be set, while their agent
    /// had never answered in that run (tenth audit #1.9): a Windows from
    /// before the agent existed heard it, with the failure tone, two
    /// minutes after every wake. Until Guest House quits.
    private static var toldClockNotSetWithoutAgent: Set<UUID> = []
    /// The longest Guest House holds the Mac's sleep for the pause.
    private static let holdLimit: Duration = .seconds(5)

    private init() {}

    /// Called once at launch by the app delegate.
    func start() {
        guard rootPort == 0 else { return }
        // The notifier IOKit hands back is only needed to stop watching,
        // which Guest House never does (2026-12-09, tenth audit, dead
        // code: it was a property nothing read).
        var notifier: io_object_t = 0
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        rootPort = IORegisterForSystemPower(refcon, &notifyPort, { refcon, _, messageType, argument in
            guard let refcon else { return }
            let coordinator = Unmanaged<SleepCoordinator>.fromOpaque(refcon).takeUnretainedValue()
            let token = Int(bitPattern: argument)
            MainActor.assumeIsolated {
                coordinator.handle(messageType, token: token)
            }
        }, &notifier)
        guard rootPort != 0, let notifyPort else {
            AVMLog.write("Guest House: Sleep — could not register for power notifications; VMs won't pause for sleep.")
            return
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(notifyPort).takeUnretainedValue(), .commonModes)
        AVMLog.write("Guest House: Sleep — watching for the Mac going to sleep.")
    }

    // From IOMessage.h, where they are macros Swift can't import:
    // iokit_common_msg(x) is sys_iokit (0xe0000000) | sub_iokit_common (0) | x.
    private static let canSystemSleep: natural_t = 0xe000_0270
    private static let systemWillSleep: natural_t = 0xe000_0280
    private static let systemHasPoweredOn: natural_t = 0xe000_0300

    private func handle(_ message: natural_t, token: Int) {
        switch message {
        case Self.canSystemSleep:
            // Idle sleep asks first; let it happen, and pause when it does.
            IOAllowPowerChange(rootPort, token)
        case Self.systemWillSleep:
            willSleep(token: token)
        case Self.systemHasPoweredOn:
            didWake()
        default:
            break
        }
    }

    private func willSleep(token: Int) {
        // Not one taking a snapshot (2026-11-09, fifth audit #13): QEMU answers
        // nothing until it ends, so `stop` timed out and stayed queued, and
        // landed after the wake: a frozen guest while Guest House said Running, with
        // nothing to resume it. The snapshot's own clock stops with the Mac.
        let machines = MachineSessions.shared.managers.filter { $0.state == .running }
        let running = machines.filter { !$0.isSaving && !$0.isRunningQMPJob }
        leftRunningForSleep = machines.filter { $0.isSaving || $0.isRunningQMPJob }
        if !leftRunningForSleep.isEmpty {
            AVMLog.write("Guest House: Sleep — \(leftRunningForSleep.count) machine(s) taking a snapshot aren't paused for sleep.")
        }
        // One that is shutting down isn't paused either (2026-12-09, tenth
        // audit #1.10): if it is still up at the wake, its clock is set then.
        leftRunningForSleep += MachineSessions.shared.managers.filter { $0.state == .stopping }
        guard !running.isEmpty else {
            IOAllowPowerChange(rootPort, token)
            return
        }
        AVMLog.write("Guest House: Sleep — the Mac is going to sleep; pausing \(running.count) machine(s).")
        let port = rootPort
        // Sleep goes ahead after the pauses, or after holdLimit if QEMU is
        // slow to answer, whichever comes first; never both.
        let once = AllowOnce(port: port, token: token)
        asleep = true
        Task { @MainActor in
            // A moment for the keys first (2026-10-29, sixth audit): the
            // keyboard lock lets go of the guest's held keys as the Mac goes
            // to sleep, through SPICE, and QEMU drops input once paused, so a
            // key held as the lid closed stayed down in Windows after wake.
            try? await Task.sleep(for: .milliseconds(300))
            // All at once (2026-10-28, code review): one slow pause used to
            // run out the hold with the next machine still running.
            await withTaskGroup(of: Void.self) { group in
                for manager in running {
                    group.addTask { @MainActor in
                        do {
                            // Only a pause that was this one's (2026-12-09,
                            // tenth audit #1.2): Pause chosen as the lid
                            // closed, or a Shut Down, got there first, and
                            // the wake resumed a machine the user had paused.
                            guard try await manager.pauseVM() else {
                                AVMLog.write("Guest House: Sleep — a machine wasn't paused for sleep: it was paused or stopping already.")
                                self.clockOnly(manager)
                                return
                            }
                            guard self.asleep else {
                                AVMLog.write("Guest House: Sleep — a pause landed after the Mac woke; resuming it at once.")
                                // Its clock stopped with the Mac all the same
                                // (tenth audit #1.10); never paused through
                                // the sleep, so the words don't say it was.
                                // 2026-12-09, review of the tenth audit's
                                // fixes: said if it can't be let go. With
                                // `try?` a refusal (a restore point being
                                // saved) left the machine paused after the
                                // wake with nothing said, and nothing to
                                // resume it but the user finding it.
                                self.lettingGo.append(manager)
                                do {
                                    try await manager.resumeVM(settingClock: false)
                                } catch {
                                    AVMLog.write("Guest House: Sleep — a late pause couldn't be let go: \(error.localizedDescription)")
                                    if !self.pausedByUserToo.contains(where: { $0 === manager }) {
                                        Announcer.shared.announce("\(manager.machineName) was paused as the Mac went to sleep and could not be resumed. Reason: \(reasonSentence(error, next: "choose Resume in its row."))", tone: .failure)
                                    }
                                }
                                self.lettingGo.removeAll { $0 === manager }
                                // The user's own Pause came in while this
                                // one was being let go (leavePausedAtWake):
                                // they were told it stays paused, so it is
                                // paused again.
                                if self.pausedByUserToo.contains(where: { $0 === manager }) {
                                    self.pausedByUserToo.removeAll { $0 === manager }
                                    if manager.state == .running, (try? await manager.pauseVM()) != true, manager.state == .running {
                                        Announcer.shared.announce("\(manager.machineName) is running: it couldn't be paused again after the Mac woke. Next: choose Pause in its row.", tone: .failure)
                                    }
                                    return
                                }
                                if manager.state == .running { Self.setClock(of: manager, wasPaused: false) }
                                return
                            }
                            self.pausedForSleep.append(manager)
                        } catch {
                            AVMLog.write("Guest House: Sleep — a pause failed (\(error.localizedDescription)); letting the Mac sleep anyway.")
                            // Not forgotten (tenth audit #1.10).
                            self.clockOnly(manager)
                        }
                    }
                }
            }
            once.allow()
        }
        Task { @MainActor in
            try? await Task.sleep(for: Self.holdLimit)
            once.allow()
        }
    }

    /// A machine that runs into the sleep unpaused: its clock is set at the
    /// wake, or now if the Mac is already awake again (2026-12-09, tenth
    /// audit #1.10). One the user paused is left: Resume sets its clock.
    private func clockOnly(_ manager: VMManager) {
        guard manager.state == .running || manager.state == .stopping else { return }
        if asleep {
            if !leftRunningForSleep.contains(where: { $0 === manager }) { leftRunningForSleep.append(manager) }
        } else {
            Self.setClock(of: manager, wasPaused: false)
        }
    }

    /// The user chose Pause for a machine this coordinator had paused for
    /// the Mac's sleep: it is theirs now, and the wake leaves it paused.
    /// True if it was one of this coordinator's. Its clock is set by the
    /// user's Resume (VMManager.resumeVM).
    /// 2026-12-09, review of the tenth audit's fixes: Pause chosen as the
    /// lid closed lost to the sleep's pause by a moment, "is paused" was
    /// said, and the wake set the machine running again. No list needs to
    /// hold a pause still in flight: pauseVM's `true` comes back to
    /// willSleep with no wait between, so the machine is in pausedForSleep
    /// (or lettingGo) before the losing Pause hears its `false`.
    func leavePausedAtWake(_ manager: VMManager) -> Bool {
        if pausedForSleep.contains(where: { $0 === manager }) {
            pausedForSleep.removeAll { $0 === manager }
            AVMLog.write("Guest House: Sleep — a machine paused for sleep was paused by the user too; it stays paused at the wake.")
            return true
        }
        if lettingGo.contains(where: { $0 === manager }) {
            if !pausedByUserToo.contains(where: { $0 === manager }) { pausedByUserToo.append(manager) }
            return true
        }
        return false
    }

    private func didWake() {
        asleep = false
        // A machine still shutting down gets one quiet try (setClock).
        let leftRunning = leftRunningForSleep.filter { $0.state == .running || $0.state == .stopping }
        leftRunningForSleep = []
        for manager in leftRunning { Self.setClock(of: manager, wasPaused: false) }
        let paused = pausedForSleep.filter { $0.state == .paused }
        pausedForSleep = []
        guard !paused.isEmpty else { return }
        Task { @MainActor in
            var resumed: [String] = []
            for manager in paused {
                let name = manager.machineName
                // Paused by the user since (review of the tenth audit's
                // fixes): theirs to resume.
                guard manager.state == .paused else { continue }
                do {
                    // The clock is set here, with words if it can't be,
                    // so resumeVM doesn't set it a second time (2026-12-09,
                    // tenth audit #1.3).
                    try await manager.resumeVM(settingClock: false)
                    // The clock, patiently, on its own (2026-11-26): said only
                    // if it can't be set in two minutes (setClock).
                    Self.setClock(of: manager, wasPaused: true)
                    resumed.append(name)
                } catch {
                    // One next step (review of the tenth audit's fixes):
                    // resumeVM's refusal during a restore point has its own.
                    Announcer.shared.announce("\(name) was paused while the Mac slept and could not be resumed. Reason: \(reasonSentence(error, next: "choose Resume in its row."))", tone: .failure)
                }
            }
            guard !resumed.isEmpty else { return }
            AVMLog.write("Guest House: Sleep — the Mac woke; \(resumed.count) machine(s) running again.")
            let names = ListFormatter.localizedString(byJoining: resumed)
            let verb = resumed.count == 1 ? "was" : "were"
            let again = resumed.count == 1 ? "is" : "are"
            Announcer.shared.announce("\(names) \(verb) paused while the Mac slept, and \(again) running again.", tone: .info)
        }
    }

    /// Sets a machine's clock to the Mac's after a wake, trying for two
    /// minutes (VMManager.setGuestClockPatiently). Only if that fails is
    /// anything said, with what to do: "may take a while to catch up" was
    /// wrong for Windows, whose own time service can leave it a day out.
    /// `wasPaused` false: the machine ran into the sleep unpaused, so the
    /// words don't speak of a pause (2026-12-09, tenth audit #5.2).
    private static func setClock(of manager: VMManager, wasPaused: Bool) {
        Task { @MainActor in
            // A try that a later wake or Resume took over has no verdict
            // (tenth audit #1.8), and neither has one for a machine that
            // has stopped or been paused since.
            guard await manager.setGuestClockPatiently() == .notSet, manager.state == .running else { return }
            // No agent to ask (tenth audit #1.9, #5.2): during Windows Setup
            // or a Linux install the failure tone came with advice that
            // can't be followed there.
            guard manager.installCompleteAtStart else {
                AVMLog.write("Guest House: Sleep — the clock of a machine still being installed couldn't be set; nothing said.")
                return
            }
            // Once for a machine whose agent has never answered in this run
            // (#1.9): it may have none, and would hear this at every wake.
            if !manager.guestClockWasSetThisRun, let id = manager.runningMachineID {
                guard !toldClockNotSetWithoutAgent.contains(id) else {
                    AVMLog.write("Guest House: Sleep — the clock couldn't be set, and the agent hasn't answered in this run; said once already.")
                    return
                }
                toldClockNotSetWithoutAgent.insert(id)
            }
            Announcer.shared.announce(clockNotSetWords(machine: manager.machineName, guest: manager.runningGuestOS, wasPaused: wasPaused), tone: .failure)
        }
    }

    /// `wasPaused` false (2026-12-09, tenth audit #5.2): "the time it was
    /// paused at" was said of machines that were never paused, those left
    /// running into the sleep while they took a snapshot.
    nonisolated static func clockNotSetWords(machine: String, guest: GuestOS?, wasPaused: Bool = true) -> String {
        if guest == .windows {
            let shows = wasPaused ? "still shows the time it was paused at" : "may be behind by as long as the Mac was asleep"
            return "\(machine)'s clock couldn't be set after the Mac slept, so it \(shows), and Windows may not correct it by itself for a long time. Next: in Windows, open Settings, then Time and language, then Date and time, and choose Sync now."
        }
        let shows = wasPaused ? "shows the time it was paused at" : "may be behind by as long as the Mac was asleep,"
        return "\(machine)'s clock couldn't be set after the Mac slept, so it \(shows) until its own time sync corrects it."
    }

    /// Calls IOAllowPowerChange once, whichever caller is first.
    @MainActor
    private final class AllowOnce {
        private let port: io_connect_t
        private let token: Int
        private var done = false
        init(port: io_connect_t, token: Int) {
            self.port = port
            self.token = token
        }
        func allow() {
            guard !done else { return }
            done = true
            IOAllowPowerChange(port, token)
        }
    }
}
