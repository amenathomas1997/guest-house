// VMSession.swift
// Guest House — accessible virtual machines

import Foundation
import Combine

/// Represents a single active or recently-ended VM session.
/// Owns the VMManager instance and bridges it to the rest of the UI.
@MainActor
final class VMSession: ObservableObject {

    // MARK: - Published State

    @Published private(set) var vmState: VMRuntimeState = .stopped
    @Published private(set) var consoleOutput: String = ""
    @Published private(set) var qemuVersion: String = ""
    /// Mirror of manager.restartingAfterInstall, so SessionGate can react
    /// when Guest House's restart after an Ubuntu install ends (see VMManager).
    @Published private(set) var restartingAfterInstall = false

    // MARK: - Dependencies

    let manager: VMManager
    /// As started; only its name follows a rename (noteRenamed).
    private(set) var configuration: VMConfiguration
    /// false: the machine's window opens without taking the Mac's
    /// keyboard (2026-10-28): a machine started when Guest House opens that has a
    /// keyboard for Windows of its own.
    var entersOnFirstShow = true
    /// Its screen is being rebuilt for a QEMU started again (2026-10-28,
    /// fifth audit): the old and new screens leave the lock alone.
    var rebuildingScreen = false
    /// A save is under way (fifth audit): Shut Down waits for it.
    var isSaving: Bool { manager.isSaving }

    // MARK: - Private

    private var cancellables = Set<AnyCancellable>()

    /// Set by forceStop, so a graceful stop that is still waiting does not
    /// announce a clean shutdown that never happened.
    private var forceStopRequested = false

    // MARK: - Init

    /// The session of the machine in front, for code outside the view
    /// tree (2026-10-25). MachineSessions owns every session and says which
    /// is in front, several being able to run at once since 2026-10-27.
    /// (2026-12-09, tenth audit: this said ContentView owned the session
    /// and that quitting shut it down through here; the quit goes through
    /// MachineSessions' whole list.)
    static var current: VMSession? { MachineSessions.shared.current }

    /// Renamed while running (2026-11-10, fourth audit of 2026-11-09 #18):
    /// what Guest House said kept the old name. The rest waits for the next start.
    func noteRenamed(_ name: String) {
        configuration.name = name
        manager.noteRenamed(name)
    }

    init(configuration: VMConfiguration) {
        self.configuration = configuration
        self.manager = VMManager()
        bindManager()
    }

    // MARK: - Binding

    private func bindManager() {
        // VMManager is @MainActor and so is VMSession, so updates already arrive
        // on the main actor. Do NOT add a `.receive(on:)` hop — that asynchronous
        // hop can deliver a state change AFTER a view has already rendered (or
        // drop it relative to the view's update cycle), which previously left the
        // UI showing "stopped" while the VM was actually running. We instead
        // forward each change synchronously inside the same main-actor turn, and
        // also fire objectWillChange so any view observing this session re-renders.
        manager.$state
            .sink { [weak self] newState in
                guard let self else { return }
                self.objectWillChange.send()
                self.vmState = newState
            }
            .store(in: &cancellables)

        manager.$consoleOutput
            .sink { [weak self] newOutput in
                guard let self else { return }
                self.consoleOutput = newOutput
            }
            .store(in: &cancellables)

        manager.$restartingAfterInstall
            .sink { [weak self] value in
                guard let self else { return }
                self.restartingAfterInstall = value
            }
            .store(in: &cancellables)

        manager.$qemuVersion
            .sink { [weak self] newVersion in
                guard let self else { return }
                self.qemuVersion = newVersion
            }
            .store(in: &cancellables)

        // A save starting or ending redraws the row (2026-10-29, sixth
        // audit): isSaving is read from the manager, and Shut Down, Save
        // and Pause stayed offered for the whole save.
        manager.$savingTask
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        // And a restore point (2026-10-29, seventh audit).
        manager.$takingRestorePoint
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Session Control

    func start() async throws {
        try await manager.startVM(configuration: configuration)
    }

    /// Quit Now (2026-10-29, seventh audit): the shutdown wait, if one is
    /// running, must not read the end as a clean shut down.
    func terminateForQuit() {
        forceStopRequested = true
        manager.terminateForQuit()
    }

    /// The main window's Stop. Asks Windows to shut down and waits until it
    /// has, so the session, and the VMManager inside it, stay alive through
    /// the whole shutdown.
    ///
    /// Why (2026-09-27): the main window used to throw the session away
    /// right after the request. VMManager's deinit then killed QEMU in the
    /// middle of Windows' shutdown, like pulling the plug, with nothing in
    /// the log, no Stopped state, and the USB watcher left running.
    /// (2026-12-09, tenth audit: MachineSessions keeps the session now, and
    /// QEMU's stderr handler holds the manager while QEMU runs, so that
    /// can't happen today; the wait is still what speaks the shutdown.)
    ///
    /// Never force-stops on its own: a Windows update can make shutdown take
    /// many minutes. After two minutes it reminds the user once, then keeps
    /// waiting. A paused VM is resumed first, because the shutdown request
    /// only reaches a running guest. Wording approved by Allison 2026-09-27.
    func stopGracefully() async throws {
        forceStopRequested = false
        // Once (2026-10-29, seventh audit): a second Shut Down started a
        // second wait, and "has shut down" was said twice.
        if case .stopping = manager.state {
            throw AVMError.refused("\(configuration.name) is already shutting down.")
        }
        // A restore point under way finishes first (seventh audit).
        if manager.takingRestorePoint {
            Announcer.shared.announce("\(configuration.name) is saving a restore point, and shuts down when that's done.", tone: .info)
            while manager.takingRestorePoint { try? await Task.sleep(for: .milliseconds(200)) }
        }
        // A save under way finishes first (2026-10-29, sixth audit): a paused
        // machine was resumed in the middle of its own save, "Shutting down"
        // was said, and then the shut down was refused. The save stops it.
        if let saving = manager.savingTask {
            AVMLog.write("VMSession: stopGracefully: a save is under way; waiting for it")
            Announcer.shared.announce("\(configuration.name) is being saved, and turns off when that's done.", tone: .info)
            _ = await saving.value
            switch manager.state {
            case .running, .paused: break   // the save failed: shut down as asked
            default: return
            }
        }
        if case .paused = manager.state {
            AVMLog.write("VMSession: stopGracefully: VM is paused; resuming before shutdown")
            try await manager.resumeVM()
        }
        Announcer.shared.announce("Shutting down \(configuration.name).", tone: .info)
        AVMLog.write("VMSession: stopGracefully: shutdown requested; waiting for the VM to stop")
        try await manager.stopVM()

        switch manager.state {
        case .stopping, .stopped, .error:
            break
        default:
            AVMLog.write("VMSession: stopGracefully: VM was not in a state that can shut down (\(manager.state)); not waiting")
            throw StopError.notRunning
        }

        let reminderAfter: TimeInterval = 120
        // The guest's agent is asked after a minute (2026-10-28, a tester:
        // Windows sometimes hangs at Shut Down): the power button is an
        // ACPI event Windows can ignore at its lock screen or behind a
        // "save your work?" question; the agent's request closes apps.
        let agentAfter: TimeInterval = 60
        let started = Date()
        var reminded = false
        var askedAgent = false
        var warnedAboutAgent = false
        // When the agent is asked: 30 seconds after the warning that says
        // so, however long the warning's own question took (sixth audit).
        // 2026-12-09, WCAG audit W12 (2.2.1): it was 15 seconds, with no
        // way to ask for more, and nobody enters a machine and answers a
        // "save your work?" question by screen reader in 15 seconds. Now 30,
        // and the count stops while the keyboard is in the machine: the
        // person is answering. When they leave it and it still hasn't shut
        // down, a new 30 seconds is said and counted, as often as they like.
        let agentWarning: TimeInterval = 30
        var agentAt = agentAfter + agentWarning - 15
        var waitedForPerson = false
        func personIsInIt() -> Bool { FocusLockManager.shared?.holdsKeyboard(for: configuration.id) == true }
        while true {
            switch manager.state {
            case .stopped:
                if forceStopRequested {
                    AVMLog.write("VMSession: stopGracefully: VM was force-stopped during shutdown")
                } else {
                    AVMLog.write("VMSession: stopGracefully: Windows has shut down after \(Int(Date().timeIntervalSince(started))) seconds")
                    Announcer.shared.announce("\(configuration.name) has shut down.", tone: .success)
                }
                return
            case .error:
                // handleQEMUProcessExit has already announced the failure.
                AVMLog.write("VMSession: stopGracefully: VM ended in an error state during shutdown")
                return
            default:
                break
            }
            // A warning first (2026-10-28, fourth audit): the agent's shut down
            // closes apps without saving, and Windows may be waiting on a
            // "save changes?" question nobody heard.
            if !warnedAboutAgent, Date().timeIntervalSince(started) >= agentAfter - 15 {
                warnedAboutAgent = true
                // Only a promise Guest House can keep (2026-10-28, fifth audit): with
                // no agent answering, nothing happened at 60 seconds, and
                // the user waited for a shut down that never came.
                let answers = await manager.guestAgentAnswers()
                // Not once it has stopped (2026-10-29, sixth audit): the ping
                // can take seconds, and "still shutting down" came right
                // before "has shut down".
                guard case .stopping = manager.state else { continue }
                if answers {
                    agentAt = Date().timeIntervalSince(started) + agentWarning
                    Announcer.shared.announce("\(configuration.name) is still shutting down. It may be asking whether to save your work. In 30 seconds Guest House makes it shut down, closing its apps without saving. To answer it first, press Command-Shift-E to enter it: Guest House waits while you are in it.", tone: .info)
                } else {
                    askedAgent = true
                    Announcer.shared.announce("\(configuration.name) is still shutting down. It may be asking whether to save your work; enter it to answer. Guest House can't hurry it, as Guest House's agent in it isn't answering; if it doesn't finish, Force Stop ends it.", tone: .info)
                }
            }
            // The person is in the machine (W12): no count while they are.
            if !askedAgent, warnedAboutAgent, personIsInIt() {
                if !waitedForPerson {
                    waitedForPerson = true
                    AVMLog.write("VMSession: stopGracefully: the keyboard is in the machine; not hurrying it while it is")
                }
                agentAt = .infinity
            } else if !askedAgent, waitedForPerson, agentAt == .infinity {
                // Out of it again, and it is still shutting down.
                agentAt = Date().timeIntervalSince(started) + agentWarning
                AVMLog.write("VMSession: stopGracefully: the keyboard is back on the Mac; a new \(Int(agentWarning)) seconds")
                Announcer.shared.announce("\(configuration.name) is still shutting down. In 30 seconds Guest House makes it shut down, closing its apps without saving. To have it wait, enter it again.", tone: .info)
            }
            if !askedAgent, Date().timeIntervalSince(started) >= agentAt {
                askedAgent = true
                if await manager.askGuestToShutDown() {
                    AVMLog.write("VMSession: stopGracefully: no shutdown after \(Int(agentAfter)) seconds; asked the guest agent")
                    Announcer.shared.announce("\(configuration.name) hasn't shut down yet. Guest House's agent in it is asking again now, which closes its open apps without saving.", tone: .info)
                } else {
                    AVMLog.write("VMSession: stopGracefully: no shutdown after \(Int(agentAfter)) seconds, and no guest agent to ask")
                    // The promise was made (seventh audit): say it can't be kept.
                    if warnedAboutAgent, case .stopping = manager.state {
                        Announcer.shared.announce("Guest House's agent in \(configuration.name) stopped answering, so Guest House can't hurry it. If it doesn't finish, Force Stop ends it.", tone: .info)
                    }
                }
            }
            if !reminded, Date().timeIntervalSince(started) >= reminderAfter {
                reminded = true
                AVMLog.write("VMSession: stopGracefully: still shutting down after \(Int(reminderAfter)) seconds; reminded the user, still waiting")
                Announcer.shared.announce("\(configuration.name) is still shutting down. You can keep waiting, or use Force Stop.", tone: .info)
            }
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    enum StopError: LocalizedError {
        case notRunning
        var errorDescription: String? {
            switch self {
            case .notRunning: return "the virtual machine was not running"
            }
        }
    }

    func forceStop() {
        forceStopRequested = true
        manager.forceStopVM()
    }

    /// What a Pause came to, when the machine is paused at the end of it.
    enum PauseOutcome {
        /// This Pause paused it.
        case paused
        /// It was paused already: by another Pause, or by QEMU itself for a
        /// disk error.
        case alreadyPaused
        /// Guest House had just paused it for the Mac's sleep, and now
        /// leaves it paused when the Mac wakes.
        case keptPausedAfterSleep

        /// The line to say for it.
        func words(machine: String) -> String {
            switch self {
            case .paused: return "\(machine) is paused."
            case .alreadyPaused: return "\(machine) was already paused."
            case .keptPausedAfterSleep: return "\(machine) was already paused for the Mac's sleep, and stays paused when the Mac wakes."
            }
        }
    }

    /// Pauses the machine. Returns only when it is paused; throws, with the
    /// reason in the user's words, when it isn't.
    /// 2026-12-09, review of the tenth audit's fixes: pauseVM's answer was
    /// thrown away here, so the row and the menu said "is paused" when it
    /// had answered false: of a machine a Shut Down had reached first,
    /// which goes on shutting down; and of one Guest House had paused a
    /// moment before for the Mac's sleep, which the wake then set running
    /// again though the user had asked for a pause. The first is now a
    /// refusal that says so. The second is made true: SleepCoordinator
    /// forgets the machine, so it stays paused until the user resumes it.
    @discardableResult
    func pause() async throws -> PauseOutcome {
        if try await manager.pauseVM() { return .paused }
        switch manager.state {
        case .paused:
            return SleepCoordinator.shared.leavePausedAtWake(manager) ? .keptPausedAfterSleep : .alreadyPaused
        case .stopping:
            throw AVMError.refused("\(configuration.name) is shutting down.")
        default:
            throw AVMError.refused("\(configuration.name) isn't running.")
        }
    }

    /// Saves the machine as it is and stops it; the next Start carries on
    /// from there (VMManager.saveStateAndStop, 2026-10-27). Spoken.
    @discardableResult
    func saveAndStop() async -> Bool {
        await manager.saveStateAndStop()
    }

    /// Whether Save is offered: an installed machine on the virtio disk.
    var canSave: Bool { manager.canSaveState }

    /// A restore point taken while it runs, with its memory. Spoken.
    func saveRunningRestorePoint(label: String) async {
        Announcer.shared.announce("Saving the restore point.", tone: .info)
        do {
            _ = try await manager.createRunningRestorePoint(label: label)
            Announcer.shared.announce("Restore point saved: \(label). It keeps open apps too.", tone: .success)
        } catch {
            // 2026-12-09, review of the tenth audit's fixes: one next step,
            // and space named only when space is the reason. "Next: free
            // some space" followed every failure: a refusal with a next
            // step of its own ("shut it down, then save one in its
            // Settings") got a second, contradictory one, and a machine
            // that only took too long was sent to free space.
            let name = configuration.name
            let full = AVMError.rawWords(of: error).lowercased().contains("no space left")
            let next = full
                ? "free some space on the drive \(name) is kept on, then try again."
                : "try again. If it fails again, shut \(name) down, then save the restore point in its Settings, under Startup and Recovery."
            Announcer.shared.announce("The restore point was not saved. Reason: \(reasonSentence(error, next: next))", tone: .failure)
        }
    }

    func resume() async throws {
        try await manager.resumeVM()
    }

    /// Resets the guest via VMManager's QMP `system_reset` — the virtual
    /// reset button (Virtual Machine menu, Cmd-Shift-R). Second member of the
    /// "send system key" family, matching the sendCtrlAltDel forwarder shape
    /// (non-throwing; the manager reports failure via console + log). Also
    /// the recovery experiment for the stochastic firmware reboot wedge
    /// (upstream QEMU/edk2 — UTM issue #7648); see resetVM's doc comment in
    /// VMManager for the full story.
    @discardableResult
    func reset() async -> Bool {
        await manager.resetVM()
    }

    /// Sends Ctrl+Alt+Delete to the guest via VMManager's QMP-level key
    /// injection. This chord CANNOT be typed from the host: Control+Option is
    /// the VoiceOver modifier, so macOS/VoiceOver consumes it before Guest House ever
    /// sees a keydown (verified by test — VoiceOver pings and nothing transits,
    /// even with the VO pass-through command). QMP send-key injects at the
    /// virtual-hardware level, bypassing host keyboard forwarding entirely.
    /// First member of the "send system key" family (menu command in the App's
    /// Commands block).
    @discardableResult
    func sendCtrlAltDel() async -> Bool {
        await manager.sendCtrlAltDel()
    }

    // MARK: - Convenience

    var isRunning: Bool { vmState == .running }
    /// Up, whether running or paused (2026-10-30), as the dashboard and
    /// Command-Tab count it.
    var isRunningOrPaused: Bool { vmState == .running || vmState == .paused }

    var spiceSocketPath: String { manager.spiceSocketPath }
}
