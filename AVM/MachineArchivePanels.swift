// MachineArchivePanels.swift
// Guest House — accessible virtual machines
//
// Export Virtual Machine… and Import Virtual Machine… (2026-10-26): the
// panels, the checks a user hears before anything is written, and the
// spoken progress. The copying and every rule about what goes into a
// package are MachineArchive.swift, where the tests reach them.
//
// SPOKEN, START TO END: a refusal says why and what to do next; a copy
// says where it's going and how big it is when it starts, then every 10
// percent for anything over 2 gigabytes (an export to a USB drive can take
// most of an hour, and silence for that long is indistinguishable from a
// hang), then how it ended. Cancelling a panel is the user's own action and
// is only logged, as Delete's Cancel is.
//
// ONE AT A TIME: while a copy runs, that machine can't be started, changed
// in Settings or deleted (refusesWhileBusy), and a second export or import
// is refused with the name of the one running. Quitting asks first
// (QuitCoordinator).
//
// PRIVACY: the log gets machine names, sizes and "your Mac" or the drive's
// name, never a password, and paths only through AVMLog's sanitizer.

import AppKit
import Virtualization
import Combine

@MainActor
final class MachineArchiveController: ObservableObject {
    static let shared = MachineArchiveController()

    /// The machine being exported, or the id the imported one will have;
    /// nil when nothing is being copied.
    @Published private(set) var busyMachineID: UUID?
    /// "exporting Work PC", for refusals and the quit question.
    @Published private(set) var activity: String?

    /// Progress is spoken only for copies at least this big.
    private static let speakProgressFrom: UInt64 = 2_000_000_000
    /// Room left over on the destination, so the copy never fills a drive
    /// to the last byte.
    private static let spareBytes: UInt64 = 512 * 1_048_576

    private init() {}

    /// True, after saying why, when `config` is being copied right now.
    func refusesWhileBusy(_ config: VMConfiguration) -> Bool {
        guard let message = busyMessage(for: config) else { return false }
        Announcer.shared.announce(message, tone: .failure)
        return true
    }

    /// Why `config` can't be used right now, while it's being copied; for
    /// callers that answer instead of speaking (avmctl, a Windows app's
    /// Mac app).
    func busyMessage(for config: VMConfiguration) -> String? {
        guard busyMachineID == config.id, let activity else { return nil }
        return "Guest House is \(activity). Wait until it's done, then try again."
    }

    // MARK: - Export

    func export(_ config: VMConfiguration, isRunning: Bool) {
        UsageCounts.note(.exportImport)   // fork-only-line
        let name = config.name
        if let activity {
            refuse("Guest House is already \(activity). Next: try again when it's done.", log: "another copy is running")
            return
        }
        if isRunning {
            refuse("\(name) is running. Next: shut it down, then export it.", log: "'\(name)' is running")
            return
        }
        let dir: URL
        do {
            dir = try config.directoryURL()
        } catch {
            refuse("Guest House can't find \(name)'s folder. Reason: \(error.localizedDescription) Next: if it's on an external drive, connect the drive, then try again.", log: "no folder for '\(name)'")
            return
        }
        if let problem = MachineArchive.exportProblemNow(for: config, vmDirectory: dir) {
            refuse("\(problem) Nothing was exported.", log: "'\(name)' can't be exported now")
            return
        }

        // A macOS machine's restore points are APFS clones: free beside the
        // disk, a full copy each anywhere else. The user decides.
        let isMac = config.guestOS == .macOS
        var includeRestorePoints = true
        let pointCount = isMac ? MacRestorePoints.list(MacGuestFiles(folder: dir)).count : 0
        if pointCount > 0 {
            let alert = NSAlert()
            alert.messageText = "Include \(name)'s restore points?"
            alert.informativeText = "\(name) has \(pointCount == 1 ? "one restore point" : "\(pointCount) restore points"). On another drive each one is a full copy of the disk, so they can make the export several times larger. Leave them out to export the machine only as it is now."
            alert.addButton(withTitle: "Include Restore Points")
            alert.addButton(withTitle: "Leave Them Out")
            alert.addButton(withTitle: "Cancel")
            switch alert.runModal() {
            case .alertFirstButtonReturn: includeRestorePoints = true
            case .alertSecondButtonReturn: includeRestorePoints = false
            default:
                AVMLog.write("Guest House: Export — cancelled at the restore points question for '\(name)'.")
                return
            }
        }

        let packageName = MachineArchive.packageName(for: config)
        let panel = NSSavePanel()
        panel.title = "Export \(name)"
        panel.message = "Choose where to save \(name), such as an external drive. Guest House saves it as a folder named \(packageName), which Import Virtual Machine brings back."
        panel.prompt = "Export"
        panel.nameFieldLabel = "Save As:"
        panel.nameFieldStringValue = packageName
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        guard panel.runModal() == .OK, var package = panel.url else {
            AVMLog.write("Guest House: Export — save panel cancelled for '\(name)'.")
            return
        }
        // Started under the panel (2026-10-29, sixth audit): avmctl can start
        // it meanwhile, and a running machine's disk was copied mid-change.
        if Self.isRunningNow(config) {
            refuse("\(name) started while you chose where to save it, so it wasn't exported. Next: shut it down, then export it.", log: "'\(name)' started under the save panel")
            return
        }
        if package.pathExtension.lowercased() != MachineArchive.packageExtension {
            package.appendPathExtension(MachineArchive.packageExtension)
            // The panel asked about replacing the name as typed, not this one.
            if FileManager.default.fileExists(atPath: package.path) {
                refuse("Something named \(package.lastPathComponent) is already there. Nothing was exported. Next: export again and choose another name.", log: "name taken")
                return
            }
        }
        let parent = package.deletingLastPathComponent()
        let place = MachineArchive.placeName(of: parent)
        let dirPath = dir.standardizedFileURL.path
        if parent.standardizedFileURL.path == dirPath || parent.standardizedFileURL.path.hasPrefix(dirPath + "/") {
            refuse("That folder is inside \(name) itself. Nothing was exported. Next: choose another folder or drive.", log: "destination inside the machine")
            return
        }

        let plan: MachineFileCopier.Plan
        let manifest: Data
        do {
            plan = try MachineArchive.exportPlan(vmDirectory: dir, isMac: isMac, includeRestorePoints: includeRestorePoints)
            manifest = try MachineArchive.manifestData(for: config, appVersion: Self.appVersion)
        } catch {
            refuse("Guest House couldn't read \(name)'s files, so nothing was exported. Reason: \(error.localizedDescription) Next: try again. If it fails again, choose Help, then Report a Problem.", log: "plan failed for '\(name)'")
            return
        }
        let needed = MachineFileCopier.bytesNeeded(plan, from: dir, to: parent)
        if let free = MachineFileCopier.availableBytes(at: parent), free < needed + Self.spareBytes {
            refuse("There isn't room for \(name) on \(place). It needs \(MachineArchive.spokenSize(needed)), and \(MachineArchive.spokenSize(free)) is free. Nothing was exported. Next: free some space, or choose another drive.", log: "not enough space for '\(name)' (\(needed) needed, \(free) free)")
            return
        }

        begin("exporting \(name)", id: config.id)
        AVMLog.write("Guest House: Export — '\(name)' to \(place), \(plan.entries.count) items, \(needed) bytes needed, restore points \(includeRestorePoints ? "included" : "left out").")
        Announcer.shared.announce("Exporting \(name) to \(place): \(MachineArchive.spokenSize(plan.allocatedBytes)). \(plan.allocatedBytes >= Self.speakProgressFrom ? "Guest House will say how it's going. " : "")Don't start \(name)\(place == "your Mac" ? "" : " or disconnect the drive") until it's done.", tone: .info)

        let ticker = ProgressTicker(verb: "Exporting", name: name, speaks: plan.allocatedBytes >= Self.speakProgressFrom)
        Task { @MainActor in
            let result = await Task.detached(priority: .userInitiated) { () throws -> Void in
                try MachineArchive.writePackage(plan: plan, from: dir, to: package, manifest: manifest) { done, total in
                    ticker.report(done, of: total)
                }
            }.result
            self.end()
            switch result {
            case .success:
                AVMLog.write("Guest House: Export — '\(name)' exported to \(place).")
                Announcer.shared.announce("\(name) is exported to \(place), in the folder \(package.lastPathComponent). To bring it back, on this Mac or another, choose Import Virtual Machine in the Virtual Machine menu.", tone: .success)
            case .failure(let error):
                AVMLog.write("Guest House: Export — FAILED for '\(name)': \(error.localizedDescription)")
                Announcer.shared.announce("Exporting \(name) failed, and nothing half-written was left on \(place). \(name) itself is untouched. Reason: \(error.localizedDescription) Next: check the drive is connected and has room, then export again.", tone: .failure)
            }
        }
    }

    // MARK: - Export for UTM (2026-11-17, UTMExport.swift)

    /// A copy of a Windows or Linux machine that UTM opens: asks where,
    /// then writes "<Name>.utm" there, speaking how it goes. The machine
    /// itself isn't changed. `folder` and `done` are the test job's: no
    /// panel, and the result handed back.
    func exportForUTM(_ config: VMConfiguration, isRunning: Bool, into folder: URL? = nil, done: ((Bool) -> Void)? = nil) {
        UsageCounts.note(.exportImport)   // fork-only-line
        let name = config.name
        func refuse(_ words: String, log: String) {
            self.refuse(words, log: log)
            done?(false)
        }
        if let activity {
            refuse("Guest House is already \(activity). Next: try again when it's done.", log: "another copy is running")
            return
        }
        if let problem = UTMExport.problem(for: config) {
            refuse("\(problem) Nothing was exported.", log: "'\(name)' can't go to UTM")
            return
        }
        if isRunning || Self.isRunningNow(config) {
            refuse("\(name) is running. Next: shut it down, then export it for UTM.", log: "'\(name)' is running")
            return
        }
        let dir: URL
        do {
            dir = try config.directoryURL()
        } catch {
            refuse("Guest House can't find \(name)'s folder. Reason: \(error.localizedDescription) Next: if it's on an external drive, connect the drive, then try again.", log: "no folder for '\(name)'")
            return
        }
        if let problem = MachineArchive.exportProblemNow(for: config, vmDirectory: dir) {
            refuse("\(problem) Nothing was exported.", log: "'\(name)' can't be exported now")
            return
        }
        let fm = FileManager.default
        let store = dir.appendingPathComponent("nvram.fd")
        guard fm.fileExists(atPath: store.path) else {
            refuse("\(name) has never been started, so there is nothing for UTM to start from. Next: start it once, shut it down, then export it for UTM.", log: "'\(name)' has no variable store")
            return
        }
        guard let resources = Bundle.main.resourceURL,
              fm.isExecutableFile(atPath: resources.appendingPathComponent("qemu-img").path) else {
            refuse("A tool Guest House needs for this, the one that makes and checks disks, is missing from this copy of Guest House. Nothing was exported. Next: install Guest House again.", log: "qemu-img missing")
            return
        }
        let swtpm = resources.appendingPathComponent("swtpm")

        let packageName = UTMExport.packageName(for: config)
        var package: URL
        if let folder {
            package = folder.appendingPathComponent(packageName, isDirectory: true)
        } else {
            let panel = NSSavePanel()
            panel.title = "Export \(name) for UTM"
            panel.message = "Choose where to save a copy of \(name) that UTM can open. Guest House saves it as \(packageName). UTM runs it from where you save it, so choose a place it can stay."
            panel.prompt = "Export"
            panel.nameFieldLabel = "Save As:"
            panel.nameFieldStringValue = packageName
            panel.canCreateDirectories = true
            panel.isExtensionHidden = false
            guard panel.runModal() == .OK, let chosen = panel.url else {
                AVMLog.write("Guest House: UTM export — save panel cancelled for '\(name)'.")
                return
            }
            package = chosen
            if Self.isRunningNow(config) {
                refuse("\(name) started while you chose where to save it, so it wasn't exported. Next: shut it down, then export it for UTM.", log: "'\(name)' started under the save panel")
                return
            }
            if package.pathExtension.lowercased() != UTMExport.packageExtension {
                package.appendPathExtension(UTMExport.packageExtension)
                if fm.fileExists(atPath: package.path) {
                    refuse("Something named \(package.lastPathComponent) is already there. Nothing was exported. Next: export again and choose another name.", log: "name taken")
                    return
                }
            }
        }
        let parent = package.deletingLastPathComponent()
        let place = MachineArchive.placeName(of: parent)
        let dirPath = dir.standardizedFileURL.path
        if parent.standardizedFileURL.path == dirPath || parent.standardizedFileURL.path.hasPrefix(dirPath + "/") {
            refuse("That folder is inside \(name) itself. Nothing was exported. Next: choose another folder or drive.", log: "destination inside the machine")
            return
        }

        var disks = [UTMExport.Job.Disk(source: dir.appendingPathComponent(MachineArchive.diskFileName(for: config)), imageName: "disk.qcow2")]
        if config.secondDriveGB != nil, let second = RestorePoints.secondDrive(dir) {
            disks.append(UTMExport.Job.Disk(source: second, imageName: VMConfiguration.secondDriveFileName))
        }
        let drives = disks.map { UTMExport.Drive(identifier: UUID().uuidString, imageName: $0.imageName) }
        let settings: Data
        do {
            settings = try UTMExport.settingsData(for: config, drives: drives, appVersion: Self.appVersion)
        } catch {
            refuse("Guest House couldn't write \(name)'s settings for UTM, so nothing was exported. Reason: \(error.localizedDescription) Next: try again. If it fails again, choose Help, then Report a Problem.", log: "settings failed for '\(name)'")
            return
        }
        let wantsTPM = UTMExport.usesTPM(config)
        let job = UTMExport.Job(disks: disks, variableStore: store,
                                tpmState: wantsTPM ? dir.appendingPathComponent("tpm-state") : nil,
                                settings: settings, qemuImg: resources.appendingPathComponent("qemu-img"),
                                swtpm: fm.isExecutableFile(atPath: swtpm.path) ? swtpm : nil)
        let needed = UTMExport.bytesNeeded(job)
        if let free = MachineFileCopier.availableBytes(at: parent), free < needed + Self.spareBytes {
            refuse("There isn't room for \(name) on \(place). It needs \(MachineArchive.spokenSize(needed)), and \(MachineArchive.spokenSize(free)) is free. Nothing was exported. Next: free some space, or choose another drive.", log: "not enough space for '\(name)' (\(needed) needed, \(free) free)")
            return
        }

        begin("exporting \(name) for UTM", id: config.id)
        let speaks = needed >= Self.speakProgressFrom
        AVMLog.write("Guest House: UTM export — '\(name)' to \(place), \(disks.count) disk\(disks.count == 1 ? "" : "s"), \(needed) bytes needed, TPM \(wantsTPM ? "wanted" : "not wanted").")
        Announcer.shared.announce("Exporting \(name) for UTM to \(place): up to \(MachineArchive.spokenSize(needed)). \(speaks ? "Guest House will say how it's going. " : "")Don't start \(name)\(place == "your Mac" ? "" : " or disconnect the drive") until it's done.", tone: .info)

        let ticker = ProgressTicker(verb: "Exporting", name: name, speaks: speaks)
        let isWindows = config.guestOS == .windows
        let utmOpenAtStart = Self.utmIsOpen
        Task { @MainActor in
            let result = await Task.detached(priority: .userInitiated) { () throws -> UTMExport.Outcome in
                try UTMExport.writePackage(job, to: package) { fraction in
                    ticker.report(UInt64(fraction * 1000), of: 1000)
                }
            }.result
            self.end()
            switch result {
            case .success(let outcome):
                AVMLog.write("Guest House: UTM export — '\(name)' exported to \(place); TPM carried: \(outcome.tpmCarried.map { $0 ? "yes" : "no" } ?? "not wanted").")
                var words = "\(name) is ready for UTM on \(place), as \(package.lastPathComponent). Next: in UTM, choose File, then Open, and choose it. UTM runs it from there, so leave it in place. \(name) is still in Guest House, unchanged; its restore points and Guest House's own settings didn't go with the copy."
                if outcome.tpmCarried == false, isWindows {
                    words += " One thing didn't go: the contents of its security chip, the TPM. In UTM, Windows may ask you to set up your PIN again, and if its drive is encrypted with BitLocker it will ask for the recovery key."
                }
                let utmWasOpen = utmOpenAtStart || Self.utmIsOpen
                if utmWasOpen { AVMLog.write("Guest House: UTM export — UTM was open; said to quit and reopen it.") }
                words += UTMExport.openUTMAdvice(utmWasOpen: utmWasOpen)
                Announcer.shared.announce(words, tone: .success)
                done?(true)
            case .failure(let error):
                AVMLog.write("Guest House: UTM export — FAILED for '\(name)': \(error.localizedDescription)")
                Announcer.shared.announce("Exporting \(name) for UTM failed, and nothing half-written was left on \(place). \(name) itself is untouched. Reason: \(error.localizedDescription) Next: check the drive is connected and has room, then try again.", tone: .failure)
                done?(false)
            }
        }
    }

    /// Whether UTM is running on this Mac now (2026-11-19, UTMExport.openUTMAdvice).
    static var utmIsOpen: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: UTMExport.utmBundleIdentifier).isEmpty
    }

    // MARK: - Automatic backup (2026-11-01, MachineBackups.swift)

    /// 2026-12-09, tenth audit #1.19: when "there isn't room" was last said
    /// for each machine. Said once a day, as the missing folder is, not at
    /// every hourly look.
    private var toldNoRoom: [UUID: Date] = [:]

    /// One backup, with no questions; true when it's done. A machine that's
    /// busy, running or saved is left for a later look, saying nothing.
    func backUp(_ config: VMConfiguration, into folder: URL) async -> Bool {
        let name = config.name
        let id = config.id
        guard activity == nil, !Self.isRunningNow(config), !QEMUSavedState.looksSavedOrWaiting(config),
              let dir = try? config.directoryURL(),
              MachineArchive.diskWorkProblem(for: config) == nil,
              MachineArchive.exportProblem(for: config, vmDirectory: dir) == nil else { return false }
        let ext = MachineArchive.packageExtension
        let base = config.backupBaseName
        let package = folder.appendingPathComponent(BackupSchedule.name(base: base, ext: ext, date: Date()), isDirectory: true)
        let dirPath = dir.standardizedFileURL.path
        guard !folder.standardizedFileURL.path.hasPrefix(dirPath + "/"), folder.standardizedFileURL.path != dirPath else { return false }
        let place = MachineArchive.placeName(of: folder)
        let isMac = config.guestOS == .macOS
        let spare = Self.spareBytes
        // 2026-12-09, tenth audit #1.19: everything that reads the backup
        // folder, walks the machine's files or waits for pgrep, off the
        // main actor. With the folder on a sleeping disk or a slow share,
        // each of these held up Guest House's speech once an hour.
        let look = await Task.detached(priority: .utility) { () -> BackupLook in
            if VMManager.hasOrphanedQEMU(id) { return .stillRunning }
            if FileManager.default.fileExists(atPath: package.path) { return .alreadyThere }
            do {
                let plan = try MachineArchive.exportPlan(vmDirectory: dir, isMac: isMac, includeRestorePoints: false)
                let needed = MachineFileCopier.bytesNeeded(plan, from: dir, to: folder)
                if let free = MachineFileCopier.availableBytes(at: folder), free < needed + spare { return .noRoom }
                return .ready(plan, needed)
            } catch {
                return .unreadable(error.localizedDescription)
            }
        }.value
        let plan: MachineFileCopier.Plan
        let needed: UInt64
        switch look {
        case .stillRunning, .alreadyThere:
            return false
        case .noRoom:
            AVMLog.write("Guest House: Backup — no room for '\(name)' on \(place)")
            let now = Date()
            if toldNoRoom[id].map({ now.timeIntervalSince($0) > 86_400 }) ?? true {
                toldNoRoom[id] = now
                Announcer.shared.announce("\(name) wasn't backed up: there isn't room on \(place). Next: free some space there. Its older backups are still there.", tone: .failure)
            }
            return false
        case .unreadable(let reason):
            AVMLog.write("Guest House: Backup — FAILED for '\(name)': \(reason)")
            // 2026-12-09, WCAG audit W4 (3.3.3): a next step, here and where the copy fails.
            Announcer.shared.announce("\(name) wasn't backed up. Reason: \(reason) Its older backups are still there. Next: check that the backup folder's drive is connected and has room. Guest House tries again within the hour.", tone: .failure)
            return false
        case .ready(let found, let bytes):
            plan = found
            needed = bytes
        }
        // The look took a while: started, or its disk taken up by other
        // work, or another copy begun, meanwhile. Left for a later look.
        guard activity == nil, !Self.isRunningNow(config), !QEMUSavedState.looksSavedOrWaiting(config),
              MachineArchive.diskWorkProblem(for: config) == nil else { return false }
        do {
            let manifest = try MachineArchive.manifestData(for: config, appVersion: Self.appVersion)
            begin("backing up \(name)", id: id)
            AVMLog.write("Guest House: Backup — '\(name)' to \(place), \(needed) bytes needed")
            let ticker = ProgressTicker(verb: "Backing up", name: name, speaks: false)
            let result = await Task.detached(priority: .utility) { () throws -> Void in
                // 2026-12-09, tenth audit #1.4: a backup cut short (a quit, a
                // crash, the drive pulled) left its hidden partial copy, up to
                // the machine's full size, and nothing ever removed it: a
                // backup's name carries the minute, so writePackage's own
                // clearing never matched an earlier one.
                for leftover in MachineArchive.removeBackupLeftovers(in: folder, base: base) {
                    AVMLog.write("Guest House: Backup — removed \(leftover), left by a backup that was cut short")
                }
                try MachineArchive.writePackage(plan: plan, from: dir, to: package, manifest: manifest) { done, total in
                    ticker.report(done, of: total)
                }
                // Only now that the new one is whole.
                let fm = FileManager.default
                let names = (try? fm.contentsOfDirectory(atPath: folder.path)) ?? []
                // Only this machine's, by the id inside, and to the Trash (2026-11-05
                // audit): "Win:11" and "Win-11" have the same file names.
                let mine = names.filter { MachineArchive.packageMachineID(folder.appendingPathComponent($0)) == id }
                for old in BackupSchedule.oldOnes(in: mine, base: base, ext: ext) {
                    AVMLog.write("Guest House: Backup — moving the older \(old) to the Trash")
                    do {
                        try fm.trashItem(at: folder.appendingPathComponent(old), resultingItemURL: nil)
                    } catch {
                        // No Trash on a share (2026-11-05, second audit): left, they
                        // piled up one a day until "there isn't room". A newer backup
                        // is whole, so this one goes outright.
                        AVMLog.write("Guest House: Backup — \(old) couldn't go to the Trash (\(error.localizedDescription)); removing it")
                        try? fm.removeItem(at: folder.appendingPathComponent(old))
                    }
                }
            }.result
            end()
            try result.get()
            toldNoRoom[id] = nil
            AVMLog.write("Guest House: Backup — '\(name)' done")
            Announcer.shared.announce("\(name) is backed up to \(place).", tone: .info, routine: true)
            return true
        } catch {
            AVMLog.write("Guest House: Backup — FAILED for '\(name)': \(error.localizedDescription)")
            Announcer.shared.announce("\(name) wasn't backed up. Reason: \(error.localizedDescription) Its older backups are still there. Next: check that the backup folder's drive is connected and has room. Guest House tries again within the hour.", tone: .failure)
            return false
        }
    }

    // MARK: - Duplicate (2026-10-27)

    /// A second machine just like this one, as Hyper-V's and VMware's
    /// clones are: every file cloned (APFS, so nearly free on the same
    /// disk until either changes), with a new id, so its identity, sockets
    /// and files are its own and both can run at once. A macOS copy gets a
    /// new machine identifier and network address, so macOS sees a
    /// different Mac. Asks for its name; spoken.
    func duplicate(_ config: VMConfiguration, isRunning: Bool, into store: VMStore, name proposed: String? = nil) {
        let name = config.name
        if let activity {
            refuse("Guest House is already \(activity). Next: try again when it's done.", log: "another copy is running")
            return
        }
        if isRunning {
            refuse("\(name) is running. Next: shut it down, then duplicate it.", log: "'\(name)' is running")
            return
        }
        let dir: URL
        do {
            dir = try config.directoryURL()
        } catch {
            refuse("Guest House can't find \(name)'s folder. Reason: \(error.localizedDescription) Next: if it's on an external drive, connect the drive, then try again.", log: "no folder for '\(name)'")
            return
        }
        if let problem = MachineArchive.exportProblemNow(for: config, vmDirectory: dir) {
            refuse(problem.replacingOccurrences(of: "export", with: "duplicate") + " Nothing was duplicated.", log: "'\(name)' can't be duplicated now")
            return
        }
        if QEMUSavedState.looksSavedOrWaiting(config) {
            refuse("\(name) is saved with its apps open. Next: start it, shut it down, then duplicate it.", log: "'\(name)' is saved")
            return
        }

        let suggested = MachineArchive.uniqueName("\(name) copy", existing: store.configurations.map(\.name))
        let newName: String
        if let proposed {
            newName = MachineArchive.uniqueName(proposed, existing: store.configurations.map(\.name))
        } else {
            let alert = NSAlert()
            alert.messageText = "Duplicate \(name)?"
            alert.informativeText = "The copy is a second machine just like \(name) now, with its own settings and files; both can run at once. On this Mac it takes almost no extra space until one of them changes."
            let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
            field.stringValue = suggested
            field.setAccessibilityLabel("Name of the copy")
            alert.accessoryView = field
            alert.addButton(withTitle: "Duplicate")
            alert.addButton(withTitle: "Cancel")
            alert.window.initialFirstResponder = field
            guard alert.runModal() == .alertFirstButtonReturn else {
                AVMLog.write("Guest House: Duplicate — cancelled for '\(name)'.")
                return
            }
            let typed = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            newName = MachineArchive.uniqueName(typed.isEmpty ? suggested : typed, existing: store.configurations.map(\.name))
        }
        // Started under the question (2026-10-29, sixth audit).
        if Self.isRunningNow(config) {
            refuse("\(name) started while you were asked, so it wasn't duplicated. Next: shut it down, then duplicate it.", log: "'\(name)' started under the question")
            return
        }

        let plan: MachineFileCopier.Plan
        let container: URL
        do {
            plan = try MachineFileCopier.plan(source: dir) { relative in
                let file = (relative as NSString).lastPathComponent
                // The loaded marker travels (2026-10-29, sixth audit): left
                // out, a saved state whose delete had failed was loaded by
                // the copy's first Start, over the copy's disk.
                return MachineArchive.importSkips(relative)
                    || [QEMUSavedState.hintFile, QEMUSavedState.resumeFile, VMManager.probeFile].contains(file)
            }
            container = try VMConfiguration.defaultVMsContainer()
        } catch {
            refuse("Guest House couldn't read \(name)'s files, so nothing was duplicated. Reason: \(error.localizedDescription) Next: try again. If it fails again, choose Help, then Report a Problem.", log: "plan failed for '\(name)'")
            return
        }
        let needed = MachineFileCopier.bytesNeeded(plan, from: dir, to: container)
        if let free = MachineFileCopier.availableBytes(at: container), free < needed + Self.spareBytes {
            refuse("There isn't room on your Mac for a copy of \(name). It needs \(MachineArchive.spokenSize(needed)), and \(MachineArchive.spokenSize(free)) is free. Nothing was duplicated. Next: free some space, then duplicate it again.", log: "not enough space to duplicate '\(name)'")
            return
        }

        let id = UUID()
        begin("duplicating \(name)", id: config.id)
        AVMLog.write("Guest House: Duplicate — '\(name)' as '\(newName)', \(plan.entries.count) items, \(needed) bytes needed.")
        Announcer.shared.announce("Duplicating \(name) as \(newName).", tone: .info)
        let ticker = ProgressTicker(verb: "Duplicating", name: name, speaks: needed >= Self.speakProgressFrom)
        Task { @MainActor in
            let result = await Task.detached(priority: .userInitiated) { () throws -> URL in
                try MachineArchive.copyIn(plan: plan, from: dir, container: container, id: id) { done, total in
                    ticker.report(done, of: total)
                }
            }.result
            self.end()
            switch result {
            case .success(let folder):
                var copy = MachineArchive.importedConfiguration(config, id: id, folder: folder, existingNames: store.configurations.map(\.name), fromThisMac: true)
                // Still unique once the copy is done (2026-10-29, sixth audit):
                // a machine given that name during the copy made two of one name.
                copy.name = MachineArchive.uniqueName(newName, existing: store.configurations.map(\.name))
                copy.isTemplate = nil
                if copy.guestOS == .macOS {
                    // Its own Mac to macOS: a new identifier and address.
                    let files = MacGuestFiles(folder: folder)
                    try? VZMacMachineIdentifier().dataRepresentation.write(to: files.machineIdentifier)
                    try? FileManager.default.removeItem(at: files.macAddress)
                }
                store.save(copy)
                AVMLog.write("Guest House: Duplicate — '\(newName)' added to the list.")
                // Remote Desktop isn't copied (2026-10-28, fifth audit: the
                // copy has no keychain password and would claim the port).
                let remote = config.remoteDesktopUser != nil ? " Remote Desktop is off in the copy; turn it on in its settings if you want it." : ""
                Announcer.shared.announce("\(newName) is ready, a copy of \(name). It's in the Virtual Machines list.\(remote)", tone: .success)
            case .failure(let error):
                AVMLog.write("Guest House: Duplicate — FAILED for '\(name)': \(error.localizedDescription)")
                // 2026-12-09, review of the tenth audit's fixes: the room was
                // checked before the copy began, so "Next: free some space"
                // after every failure sent the user to free space for a
                // file macOS wouldn't let Guest House read, and doubled a
                // next step the reason already had. Space is named only
                // when the copy did run out of it.
                let codes = [error as NSError, (error as NSError).userInfo[NSUnderlyingErrorKey] as? NSError].compactMap { $0 }
                let full = codes.contains {
                    ($0.domain == NSCocoaErrorDomain && $0.code == NSFileWriteOutOfSpaceError) || ($0.domain == NSPOSIXErrorDomain && $0.code == Int(ENOSPC))
                }
                let next = full ? "free some space, then duplicate it again." : "try again. If it fails again, choose Help, then Report a Problem."
                Announcer.shared.announce("Duplicating \(name) failed. Nothing was added, and \(name) is untouched. Reason: \(reasonSentence(error, next: next))", tone: .failure)
            }
        }
    }

    // MARK: - Import

    func importMachine(into store: VMStore) {
        UsageCounts.note(.exportImport)   // fork-only-line
        if let activity {
            refuse("Guest House is already \(activity). Next: try again when it's done.", log: "another copy is running")
            return
        }
        let panel = NSOpenPanel()
        panel.title = "Import Virtual Machine"
        panel.message = "Choose a virtual machine Guest House exported: a folder whose name ends in .\(MachineArchive.packageExtension)."
        panel.prompt = "Import"
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let package = panel.url else {
            AVMLog.write("Guest House: Import — open panel cancelled.")
            return
        }
        let place = MachineArchive.placeName(of: package)

        let manifest: MachineArchive.Manifest
        let plan: MachineFileCopier.Plan
        let container: URL
        do {
            manifest = try MachineArchive.readPackage(package)
            plan = try MachineArchive.importPlan(package: package)
            container = try VMConfiguration.defaultVMsContainer()
            try FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
        } catch {
            refuse(error.localizedDescription, log: "package refused")
            return
        }
        let original = manifest.configuration
        let name = MachineArchive.uniqueName(MachineArchive.cleanName(original.name), existing: store.configurations.map(\.name))
        let needed = MachineFileCopier.bytesNeeded(plan, from: package, to: container)
        if let free = MachineFileCopier.availableBytes(at: container), free < needed + Self.spareBytes {
            refuse("There isn't room on your Mac for \(name). It needs \(MachineArchive.spokenSize(needed)), and \(MachineArchive.spokenSize(free)) is free. Nothing was imported. Next: free some space, then import again.", log: "not enough space for '\(name)' (\(needed) needed, \(free) free)")
            return
        }

        let id = UUID()
        begin("importing \(name)", id: id)
        Task { @MainActor in
            // The disk names no file outside the package (2026-10-29,
            // sixth audit), checked before anything is copied.
            if let problem = await MachineArchive.diskProblem(package: package, config: original) {
                self.end()
                self.refuse(problem, log: "package disk refused")
                return
            }
            AVMLog.write("Guest House: Import — '\(name)' (\(original.guestOS.displayName)) from \(place), \(plan.entries.count) items, \(needed) bytes needed.")
            Announcer.shared.announce("Importing \(name) from \(place): \(MachineArchive.spokenSize(plan.allocatedBytes)). \(plan.allocatedBytes >= Self.speakProgressFrom ? "Guest House will say how it's going. " : "")\(place == "your Mac" ? "" : "Don't disconnect the drive until it's done.")", tone: .info)
            let ticker = ProgressTicker(verb: "Importing", name: name, speaks: plan.allocatedBytes >= Self.speakProgressFrom)
            let result = await Task.detached(priority: .userInitiated) { () throws -> URL in
                try MachineArchive.copyIn(plan: plan, from: package, container: container, id: id) { done, total in
                    ticker.report(done, of: total)
                }
            }.result
            switch result {
            case .success(let folder):
                // Again on the copy (2026-11-05 audit): a package on a drive
                // someone else controls could swap its disk between the check
                // above and the copy, and QEMU would open a Mac file with Guest House's
                // rights. The copy is Guest House's own, so it can't change now.
                if let problem = await MachineArchive.diskProblem(package: folder, config: original) {
                    try? FileManager.default.removeItem(at: folder)
                    self.end()
                    self.refuse(problem, log: "copied disk refused")
                    return
                }
                await MachineArchive.dropSavedState(in: folder, config: original)
                self.end()
                self.finishImport(original, id: id, folder: folder, into: store)
            case .failure(let error):
                self.end()
                AVMLog.write("Guest House: Import — FAILED for '\(name)': \(error.localizedDescription)")
                Announcer.shared.announce("Importing \(name) failed. Nothing was added, and nothing was left behind on your Mac. Reason: \(error.localizedDescription) Next: check the drive is connected, then import again.", tone: .failure)
            }
        }
    }

    private func finishImport(_ original: VMConfiguration, id: UUID, folder: URL, into store: VMStore) {
        let config = MachineArchive.importedConfiguration(original, id: id, folder: folder,
                                                          existingNames: store.configurations.map(\.name))
        store.save(config)
        AVMLog.write("Guest House: Import — '\(config.name)' added to the list.")
        var words = "\(config.name) is ready. It's in the Virtual Machines list."
        let cleaned = MachineArchive.cleanName(original.name)
        if config.name != cleaned {
            words += " Guest House named it \(config.name), because \(cleaned) is already in your list."
        } else if cleaned != original.name {
            words += " Guest House shortened its name."
        }
        // Lowered to this Mac's limits (2026-10-28, fifth audit): silently,
        // a saved machine's memory then couldn't load.
        if config.ramSizeGB < original.ramSizeGB || config.cpuCount < original.cpuCount {
            words += " It was made with \(original.ramSizeGB) gigabytes of memory and \(original.cpuCount) processor cores; on this Mac it gets \(config.ramSizeGB) gigabytes and \(config.cpuCount) cores."
        }
        // What was turned off, said (2026-10-29, sixth audit): it was done
        // without a word, and a shared folder or the camera seemed broken.
        var turnedOff: [String] = []
        if original.sharedFolderPath != nil { turnedOff.append("the shared folder") }
        if original.sharesMicrophone { turnedOff.append("the microphone") }
        if original.sharesCamera { turnedOff.append("the camera") }
        if original.sharesPrinters { turnedOff.append("printers") }
        if original.windowsKeyboardID != nil { turnedOff.append("the keyboard for Windows") }
        if original.usbMode != nil { turnedOff.append("the USB plug-in rule") }
        if !(original.usbRememberedDevices ?? []).isEmpty { turnedOff.append("the remembered USB devices") }
        if original.displayID != nil { turnedOff.append("the chosen monitor") }
        // 2026-12-09, tenth audit #1.14 and #2.2: what importedConfiguration
        // now also leaves behind, said for the same reason.
        if original.gpu3D == true { turnedOff.append("3D graphics") }
        if original.backupEvery != nil { turnedOff.append("automatic backups") }
        if original.noWindow == true { turnedOff.append("starting without a window") }
        if original.soundOutputUID != nil { turnedOff.append("the chosen sound output") }
        if !turnedOff.isEmpty {
            words += " Guest House turned off \(MachineArchive.spokenList(turnedOff)), which came from the other Mac; turn on what you want in Settings."
        }
        if original.inCommandTab == false || original.windowsAppsInCommandTab == false {
            words += " Its Command-Tab settings are back to the usual ones."
        }
        if original.isTemplate == true {
            words += " It was a template on the other Mac; here it's an ordinary machine, until you make it a template in Settings."
        }
        // The same Mac to macOS (2026-10-26): its MachineIdentifier is kept,
        // so copies must not run together.
        if config.guestOS == .macOS {
            let twins = MachineArchive.macOSIdentityTwins(of: folder, among: store.configurations, excluding: id)
            if let running = twins.first(where: { MacGuestRunner.shared.runningID == $0.id }) {
                words += " It's a copy of \(running.name), which is running now, and macOS sees them as the same Mac. Shut \(running.name) down before you start \(config.name)."
            } else if !twins.isEmpty {
                words += " macOS sees it as the same Mac as \(twins.map(\.name).joined(separator: " and ")), so run only one of them at a time."
            }
        }
        Announcer.shared.announce(words, tone: .success)
    }

    // MARK: - Helpers

    private func begin(_ activity: String, id: UUID) {
        self.activity = activity
        busyMachineID = id
    }

    private func end() {
        activity = nil
        busyMachineID = nil
    }

    /// Running now, whatever the caller saw before its question.
    private static func isRunningNow(_ config: VMConfiguration) -> Bool {
        if config.guestOS == .macOS { return MacGuestRunner.shared.runningID == config.id }
        // 2026-12-09, tenth audit #1.20: any session at all. One just made is
        // still "stopped" while its Start waits for a force-stopped QEMU to
        // go, up to five seconds, and a backup begun then copied a disk QEMU
        // was about to open. A session that has ended is no longer here.
        return MachineSessions.shared.session(for: config.id) != nil
    }

    private func refuse(_ words: String, log: String) {
        AVMLog.write("Guest House: Export/Import refused — \(log).")
        Announcer.shared.announce(words, tone: .failure)
    }

    private static var appVersion: String? {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    }
}

/// What the backup's look off the main actor found (2026-12-09, tenth
/// audit #1.19).
nonisolated private enum BackupLook: Sendable {
    /// A QEMU from before Guest House last closed still has the disk.
    case stillRunning
    /// A backup of this minute is already in the folder.
    case alreadyThere
    case noRoom
    case unreadable(String)
    /// The plan, and the bytes it needs in the backup folder.
    case ready(MachineFileCopier.Plan, UInt64)
}

/// Speaks "Exporting Work PC, 30 percent." at each tenth, from the copy's
/// own thread. Called by one copy at a time, in order.
nonisolated private final class ProgressTicker: @unchecked Sendable {
    private let verb: String
    private let name: String
    private let speaks: Bool
    private var lastTenth = 0

    init(verb: String, name: String, speaks: Bool) {
        self.verb = verb
        self.name = name
        self.speaks = speaks
    }

    nonisolated func report(_ done: UInt64, of total: UInt64) {
        guard speaks, total > 0 else { return }
        let tenth = Int(min(done, total) * 10 / total)
        guard tenth > lastTenth, tenth < 10 else { return }
        lastTenth = tenth
        let words = "\(verb) \(name), \(tenth * 10) percent."
        Task { @MainActor in
            // Not over a machine's screen reader (audit of 2026-11-10 #39),
            // as other progress lines; the start and end are still said.
            guard !Announcer.isHoldingRoutineLines else { return }
            Announcer.shared.announce(words, tone: .info, progress: true)
        }
    }
}

extension MachineArchive {
    /// With what the logic alone can't see: one running from before Guest House
    /// closed has a disk that's changing (2026-11-01 audit).
    @MainActor static func exportProblemNow(for configuration: VMConfiguration, vmDirectory dir: URL) -> String? {
        if let busy = diskWorkProblem(for: configuration) { return busy }
        if VMManager.hasOrphanedQEMU(configuration.id) {
            return orphanProblem(for: configuration)
        }
        return exportProblem(for: configuration, vmDirectory: dir)
    }

    /// Guest House's own work on a stopped machine's disk, which a copy
    /// must not be taken in the middle of. Only what is in memory, so it
    /// costs nothing to ask again.
    @MainActor static func diskWorkProblem(for configuration: VMConfiguration) -> String? {
        // Nor one being put back or reinstalled (2026-11-10, audit of that
        // day #17): the hourly backup could copy a disk as it was rolled
        // back, call the copy whole, and tidy older good backups away.
        if RestorePoints.restoringIDs.contains(configuration.id) {
            return "\(configuration.name) is being put back to a restore point. Next: try again when that's done."
        }
        if WindowsReinstall.preparing.contains(configuration.id) {
            return "\(configuration.name) is being made ready to reinstall. Next: try again when that's done."
        }
        // 2026-12-09, tenth audit #1.5: nor one whose disk is being repaired,
        // made larger, or having a restore point saved or deleted (DiskBusy):
        // the same scenario as #17, with a different writer.
        // 2026-12-09, review of the tenth audit's fixes: what the work may
        // be, and a way out. qemu-img has no time limit (ending a repair
        // half way would be worse), so on a drive that dropped off under
        // it the mark stays for as long as Guest House is open, and "try
        // again when that's done" was all Delete, Export and Settings
        // could say. The mark is in memory only: a new launch clears it.
        if DiskBusy.contains(configuration.id) {
            return "Guest House is working on \(configuration.name)'s disk: checking or repairing it, making it larger, or saving or deleting a restore point. Next: wait for that to finish, then try again. If it never does, quit Guest House and open it again."
        }
        return nil
    }

    @MainActor static func orphanProblem(for configuration: VMConfiguration) -> String {
        "\(configuration.name) is still running from before Guest House last closed. Next: start it, then shut it down."
    }
}
