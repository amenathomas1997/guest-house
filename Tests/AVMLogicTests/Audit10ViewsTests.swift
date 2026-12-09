// Audit10ViewsTests.swift
// Guest House — accessible virtual machines
//
// Tests for the fixes to the tenth audit (2026-12-09) in the archive, the
// backups, the keys and the usage counts: what an imported package may
// bring along, which leftovers of a backup are removed and which never
// are, both Windows keys let go for Control-Alt, and nothing counted
// before the yes being sent after it.

import XCTest
import Foundation
@testable import AVMLogic

// MARK: - #1.14, #2.2 and #1.15: what a package brings along

final class Audit10ImportedPackageTests: XCTestCase {
    private func sender() -> VMConfiguration {
        var original = VMConfiguration(name: "Work PC")
        original.gpu3D = true
        original.wantsSavedScreenReaderSetup = true
        original.backupEvery = "day"
        original.lastBackup = Date(timeIntervalSince1970: 1_000)
        original.noWindow = true
        original.isTemplate = true
        original.soundOutputUID = "the-other-Mac's-headset"
        original.soundOutputName = "Headset"
        original.soundEarChoice = "left"
        original.soundVolume = 40
        original.inCommandTab = false
        original.windowsAppsInCommandTab = false
        return original
    }

    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    func testAPackageFromElsewhereLeavesTheSendersChoicesBehind() {
        let imported = MachineArchive.importedConfiguration(sender(), id: UUID(), folder: folder, existingNames: [])
        XCTAssertNil(imported.gpu3D, "3D graphics is this Mac's user's to switch on")
        XCTAssertNil(imported.wantsSavedScreenReaderSetup, "the user's own screen reader settings aren't copied into someone else's machine")
        XCTAssertNil(imported.backupEvery)
        XCTAssertNil(imported.lastBackup)
        XCTAssertNil(imported.noWindow)
        XCTAssertNil(imported.isTemplate)
        XCTAssertNil(imported.soundOutputUID)
        XCTAssertNil(imported.soundOutputName)
        XCTAssertNil(imported.inCommandTab)
        XCTAssertNil(imported.windowsAppsInCommandTab)
        // The machine's own: they name nothing of a Mac's.
        XCTAssertEqual(imported.soundEarChoice, "left")
        XCTAssertEqual(imported.soundVolume, 40)
    }

    /// A duplicate is this Mac's own machine: it keeps them.
    func testACopyMadeOnThisMacKeepsThem() {
        let copy = MachineArchive.importedConfiguration(sender(), id: UUID(), folder: folder, existingNames: [], fromThisMac: true)
        XCTAssertEqual(copy.gpu3D, true)
        XCTAssertEqual(copy.wantsSavedScreenReaderSetup, true)
        XCTAssertEqual(copy.backupEvery, "day")
        XCTAssertEqual(copy.noWindow, true)
        XCTAssertEqual(copy.isTemplate, true)
        XCTAssertEqual(copy.soundOutputUID, "the-other-Mac's-headset")
        XCTAssertEqual(copy.inCommandTab, false)
        XCTAssertEqual(copy.windowsAppsInCommandTab, false)
    }

    /// #1.15: multiplied into bytes at Start, a hand-made number ended the app.
    func testTheSecondDrivesSizeIsKeptInRange() {
        var original = VMConfiguration(name: "PC")
        original.secondDriveGB = Int.max
        XCTAssertEqual(MachineArchive.importedConfiguration(original, id: UUID(), folder: folder, existingNames: []).secondDriveGB, 65_536)
        XCTAssertEqual(MachineArchive.importedConfiguration(original, id: UUID(), folder: folder, existingNames: [], fromThisMac: true).secondDriveGB, 65_536)
        original.secondDriveGB = -5
        XCTAssertEqual(MachineArchive.importedConfiguration(original, id: UUID(), folder: folder, existingNames: []).secondDriveGB, 1)
        original.secondDriveGB = 200
        XCTAssertEqual(MachineArchive.importedConfiguration(original, id: UUID(), folder: folder, existingNames: []).secondDriveGB, 200)
        original.secondDriveGB = nil
        XCTAssertNil(MachineArchive.importedConfiguration(original, id: UUID(), folder: folder, existingNames: []).secondDriveGB)
    }
}

// MARK: - #1.4: what a backup cut short leaves behind

final class Audit10BackupLeftoverTests: XCTestCase {
    private let ext = MachineArchive.packageExtension

    func testOnlyGuestHousesOwnWorkingNamesAreLeftovers() {
        let partial = ".Work PC backup 2026-12-01 0900.\(ext)-partial-0F3A"
        let replacing = ".Work PC backup 2026-12-01 0900.\(ext)-replacing-0F3A"
        let names = [
            partial, replacing,
            "Work PC backup 2026-12-01 0900.\(ext)",                 // a finished backup
            ".Work PC backup 2026-12-01 0900.\(ext)",                // hidden, but not a working name
            ".Work PC backup 2026-12-01 0900.\(ext)-partial-",       // nothing after it
            ".Work PC backup 2026-12-01.\(ext)-partial-0F3A",        // not a backup's date and time
            ".Work PC backup today, 9 o'clock.\(ext)-partial-0F3A",
            ".Work PC backup 2026-12-01 0900.zip-partial-0F3A",      // not a package
            ".Work PC 2 backup 2026-12-01 0900.\(ext)-partial-0F3A", // another machine's
            ".Other backup 2026-12-01 0900.\(ext)-partial-0F3A",
            "Work PC backup 2026-12-01 0900.\(ext)-partial-0F3A",    // not hidden: a person's own
            "Notes.txt", ".DS_Store",
        ]
        XCTAssertEqual(BackupSchedule.leftoverPartials(in: names, base: "Work PC", ext: ext), [partial, replacing])
        XCTAssertEqual(BackupSchedule.leftoverPartials(in: [], base: "Work PC", ext: ext), [])
    }

    /// In a real folder: the old leftover goes; one still being written,
    /// a finished backup and everything else stay.
    func testOnlyAnOldLeftoverIsRemoved() throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent("audit10-backups-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let old = ".Work PC backup 2026-12-01 0900.\(ext)-partial-OLD"
        let inUse = ".Work PC backup 2026-12-09 1000.\(ext)-partial-NEW"
        let finished = "Work PC backup 2026-12-01 0900.\(ext)"
        let someoneElse = ".Other backup 2026-12-01 0900.\(ext)-partial-OLD"
        let now = Date()
        for name in [old, inUse, finished, someoneElse] {
            let item = folder.appendingPathComponent(name, isDirectory: true)
            try fm.createDirectory(at: item, withIntermediateDirectories: true)
            let disk = item.appendingPathComponent("disk.qcow2")
            try Data("x".utf8).write(to: disk)
            if name != inUse {
                let hourAgo = now.addingTimeInterval(-3_600)
                try fm.setAttributes([.modificationDate: hourAgo], ofItemAtPath: disk.path)
                try fm.setAttributes([.modificationDate: hourAgo], ofItemAtPath: item.path)
            }
        }
        let removed = MachineArchive.removeBackupLeftovers(in: folder, base: "Work PC", now: now)
        XCTAssertEqual(removed, [old])
        let left = Set(try fm.contentsOfDirectory(atPath: folder.path))
        XCTAssertEqual(left, [inUse, finished, someoneElse])
    }

    /// A folder that isn't there: nothing happens, and nothing is thrown.
    func testAMissingFolderIsLeftAlone() {
        let nowhere = FileManager.default.temporaryDirectory.appendingPathComponent("audit10-none-\(UUID().uuidString)", isDirectory: true)
        XCTAssertEqual(MachineArchive.removeBackupLeftovers(in: nowhere, base: "Work PC"), [])
    }
}

// MARK: - #5.8: both Windows keys are let go for Control-Alt

final class Audit10ControlAltTests: XCTestCase {
    private typealias Step = ControlAltStandIn.Step
    private let leftWindows: Int32 = 0x100 | 0x5B
    private let rightWindows: Int32 = 0x100 | 0x5C
    private let n: Int32 = 0x31

    func testEveryWindowsKeyDownIsLetGo() {
        XCTAssertEqual(ControlAltStandIn.steps(key: n, windowsKeysDown: [leftWindows, rightWindows]), [
            Step(press: true, code: ControlAltStandIn.control),
            Step(press: false, code: leftWindows),
            Step(press: false, code: rightWindows),
            Step(press: true, code: n),
            Step(press: false, code: n),
            Step(press: false, code: ControlAltStandIn.control),
        ])
    }

    func testOneKeyAndNoneAreAsBefore() {
        XCTAssertEqual(ControlAltStandIn.steps(key: n, windowsKeysDown: [leftWindows]),
                       ControlAltStandIn.steps(key: n, windowsKeyDown: leftWindows))
        XCTAssertEqual(ControlAltStandIn.steps(key: n, windowsKeysDown: []),
                       ControlAltStandIn.steps(key: n, windowsKeyDown: nil))
        XCTAssertEqual(ControlAltStandIn.steps(key: n, windowsKeysDown: []).count, 4)
    }
}

// MARK: - #5.10: nothing from before the yes

final class Audit10UsageCountsTests: XCTestCase {
    func testEverythingNotedSoFarCanBeDropped() throws {
        let suite = "audit10-usage-counts-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        UsageCounts.note(.machineStarted, in: defaults)
        UsageCounts.note(.sharedFolder, in: defaults)
        XCTAssertFalse(UsageCounts.notes(in: defaults).isEmpty)
        UsageCounts.forgetAll(in: defaults)
        XCTAssertTrue(UsageCounts.notes(in: defaults).isEmpty)
        // And counting goes on from there.
        UsageCounts.note(.machineStarted, in: defaults)
        XCTAssertEqual(UsageCounts.notes(in: defaults), [UsageCounts.Note.machineStarted.rawValue: 1])
    }
}

// MARK: - Dead code removed: the Mac's kept keys are still named the same way

final class Audit10KeptKeyNameTests: XCTestCase {
    func testNamesAreJoinedAsBefore() {
        let all = MacKeptKeys.all
        XCTAssertEqual(MacKeptKeys.names([]), "")
        XCTAssertEqual(MacKeptKeys.names(Array(all.prefix(1))), all[0].name)
        XCTAssertEqual(MacKeptKeys.names(Array(all.prefix(2))), "\(all[0].name) and \(all[1].name)")
        XCTAssertEqual(MacKeptKeys.names(Array(all.prefix(3))), "\(all[0].name), \(all[1].name) and \(all[2].name)")
    }
}
