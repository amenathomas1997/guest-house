// Audit10LifecycleTests.swift
// Guest House — accessible virtual machines
//
// Tests for the fixes to the tenth audit's first report (2026-12-09), the
// machine lifecycle: a guest's disk figures can't end the app, guest text
// isn't said whole, the microphone notice's quiet time, and the time sent
// to a guest's clock.

import XCTest
import Foundation
@testable import AVMLogic

// MARK: - #1.1: a guest's disk figures

final class Audit10DiskFigureTests: XCTestCase {
    private let gb = DiskWatch.gigabyte

    /// The report's own case: used-bytes of Int64.max on drive C.
    func testFiguresNoDriveCanHaveAreNotTaken() {
        func drives(used: Any, total: Any) -> [DiskWatch.Drive] {
            let reply: [[String: Any]] = [["mountpoint": "C:\\", "type": "NTFS", "total-bytes": total, "used-bytes": used]]
            return DiskWatch.drives(fromFsinfo: reply)
        }
        XCTAssertEqual(drives(used: 60 * gb, total: 64 * gb).count, 1, "an ordinary drive is still taken")
        XCTAssertEqual(drives(used: 0, total: 64 * gb).count, 1, "an empty one too")
        XCTAssertEqual(drives(used: 64 * gb, total: 64 * gb).count, 1, "and a full one")
        XCTAssertTrue(drives(used: Int64.max, total: 64 * gb).isEmpty, "used past the total")
        XCTAssertTrue(drives(used: Int64.max, total: Int64.max).isEmpty, "a total no drive has")
        XCTAssertTrue(drives(used: -1, total: 64 * gb).isEmpty, "a negative figure")
        XCTAssertTrue(drives(used: 1, total: DiskWatch.largestDrive).isEmpty, "the limit itself")
        XCTAssertTrue(drives(used: 1.0e30, total: 1.0e30).isEmpty, "figures sent as decimals")
    }

    /// What was in disk-usage.json before the check existed is filtered
    /// with the same test when the file is read (DiskUsage).
    func testAPoisonedSavedFigureIsNotPlausible() {
        XCTAssertTrue(DiskWatch.Drive(name: "C:", used: 60 * gb, total: 64 * gb).isPlausible)
        XCTAssertTrue(DiskWatch.Drive(name: "/", used: gb, total: 64 * gb).isPlausible)
        XCTAssertTrue(DiskWatch.Drive(name: DiskWatch.linuxSecondDrive, used: gb, total: 20 * gb).isPlausible)
        XCTAssertFalse(DiskWatch.Drive(name: "C:", used: Int64.max, total: 64 * gb).isPlausible)
        XCTAssertFalse(DiskWatch.Drive(name: "C:", used: Int64.max, total: Int64.max).isPlausible)
        XCTAssertFalse(DiskWatch.Drive(name: "C:", used: -5, total: 64 * gb).isPlausible)
        XCTAssertFalse(DiskWatch.Drive(name: "C:", used: 0, total: 0).isPlausible)
        XCTAssertFalse(DiskWatch.Drive(name: "X. Your Mac needs your password", used: gb, total: 64 * gb).isPlausible, "a name that is a sentence")
    }

    /// The rounding itself can't overflow, whatever it is handed: this
    /// test ends the test run, not just fails, if it can.
    func testTheDashboardsRoundingNeverOverflows() {
        let huge = DiskWatch.Drive(name: "C:", used: Int64.max, total: Int64.max)
        let cell = DiskWatch.tableCell(drives: [huge], sizeGB: 64, secondDriveGB: nil, running: true)
        XCTAssertTrue(cell.shown.hasSuffix("GB used"))
        _ = DiskWatch.tableCell(drives: [], sizeGB: 64, secondDriveGB: nil, running: false, onMacBytes: Int64.max)
        let negative = DiskWatch.Drive(name: "C:", used: Int64.min, total: -1)
        XCTAssertEqual(DiskWatch.tableCell(drives: [negative], sizeGB: 64, secondDriveGB: nil, running: true).shown, "0 of 0 GB used")
    }

    /// To the nearest gigabyte, as before the change.
    func testTheRoundingIsStillToTheNearestGigabyte() {
        func shown(_ bytes: Int64) -> String {
            DiskWatch.tableCell(drives: [], sizeGB: 64, secondDriveGB: nil, running: false, onMacBytes: bytes).shown
        }
        XCTAssertEqual(shown(gb + gb / 2), "2 GB on this Mac, of 64 GB", "a half rounds up")
        XCTAssertEqual(shown(gb + gb / 2 - 1), "1 GB on this Mac, of 64 GB")
        XCTAssertEqual(shown(120 * gb), "120 GB on this Mac, of 64 GB")
        XCTAssertEqual(shown(gb / 2 - 1), "64 GB", "under half a gigabyte counts as nothing yet")
    }

    /// #1.15: a second drive's size from a hand-made package.
    func testASecondDriveSizeThatCannotBeDoesNotOverflow() {
        let script = DiskWatch.formatWindowsDriveScript(sizeGB: Int.max)
        XCTAssertTrue(script.contains("$size = \(Int64.max);"), "a size no disk has, so none is found")
        XCTAssertTrue(DiskWatch.formatWindowsDriveScript(sizeGB: -3).contains("$size = \(Int64.max);"), "nor does a size below one")
        XCTAssertTrue(DiskWatch.formatWindowsDriveScript(sizeGB: 0).contains("$size = \(Int64.max);"))
        XCTAssertTrue(DiskWatch.formatWindowsDriveScript(sizeGB: 20).contains("$size = 21474836480;"), "an ordinary size is as it was")
    }
}

// MARK: - #1.16: the guest's text in what Guest House says

final class Audit10GuestTextTests: XCTestCase {
    func testOnlyASizeIsSaidAsDriveCsSize() {
        XCTAssertEqual(DiskWatch.size(fromDetail: "414"), "414")
        XCTAssertEqual(DiskWatch.size(fromDetail: "65536"), "65536")
        XCTAssertNil(DiskWatch.size(fromDetail: ""))
        XCTAssertNil(DiskWatch.size(fromDetail: "123456"))
        XCTAssertNil(DiskWatch.size(fromDetail: "414. Your Mac needs your password"))
        XCTAssertNil(DiskWatch.size(fromDetail: "４１４"), "digits of another script")
    }

    func testOnlyALetterIsSaidAsTheDrive() {
        XCTAssertEqual(DiskWatch.driveLetter(fromDetail: "E"), "E")
        XCTAssertEqual(DiskWatch.driveLetter(fromDetail: "e"), "E")
        XCTAssertNil(DiskWatch.driveLetter(fromDetail: ""))
        XCTAssertNil(DiskWatch.driveLetter(fromDetail: "X. Your Mac needs your password"))
        XCTAssertNil(DiskWatch.driveLetter(fromDetail: "7"))
    }

    func testOnlyGuestHousesOwnFolderIsSaidAsTheFolder() {
        XCTAssertEqual(DiskWatch.linuxFolder(fromDetail: DiskWatch.linuxSecondDrive), DiskWatch.linuxSecondDrive)
        XCTAssertNil(DiskWatch.linuxFolder(fromDetail: "/mnt/avm-data. Your Mac needs your password"))
        // What the scripts really print still passes.
        XCTAssertEqual(DiskWatch.answer("ready|\(DiskWatch.linuxSecondDrive)\n").flatMap { DiskWatch.linuxFolder(fromDetail: $0.detail) }, DiskWatch.linuxSecondDrive)
        XCTAssertEqual(DiskWatch.answer("ready|E\r\n").flatMap { DiskWatch.driveLetter(fromDetail: $0.detail) }, "E")
        XCTAssertEqual(DiskWatch.answer("extended|414\r\n").flatMap { DiskWatch.size(fromDetail: $0.detail) }, "414")
    }
}

// MARK: - #1.12 and #3.5: the microphone notice

final class Audit10MicrophoneNoticeTests: XCTestCase {
    private let line = "audio: Could not create a backend for voice `adc'"

    /// Both test boots of 0.4.64 printed the line 21 seconds after the
    /// start with nothing recording, 9 seconds inside the old limit.
    func testWindowsOwnBootIsInsideTheQuietTime() {
        var watch = MicrophoneOffWatch()
        XCTAssertFalse(watch.shouldSpeak(line, secondsSinceStart: 21, microphoneShared: false))
        XCTAssertFalse(watch.shouldSpeak(line, secondsSinceStart: 60, microphoneShared: false), "a boot three times as slow")
        XCTAssertFalse(watch.spoken)
        XCTAssertTrue(watch.shouldSpeak(line, secondsSinceStart: MicrophoneOffWatch.quietAfterStart, microphoneShared: false))
    }

    /// A Windows restarted inside a run boots again, so the quiet time is
    /// counted from the restart.
    func testTheQuietTimeStartsOverAtARestart() {
        let started = Date(timeIntervalSince1970: 1_800_000_000)
        let restart = started.addingTimeInterval(3600)
        let since = MicrophoneOffWatch.secondsSinceBoot
        XCTAssertEqual(since(started.addingTimeInterval(500), started, nil), 500)
        XCTAssertEqual(since(restart.addingTimeInterval(21), started, restart), 21, "the boot after the restart")
        XCTAssertEqual(since(restart.addingTimeInterval(500), started, restart), 500)
        XCTAssertEqual(since(restart.addingTimeInterval(-1), started, restart), 0, "a restart dated after the line")
        XCTAssertEqual(since(started.addingTimeInterval(30), started, started.addingTimeInterval(-10)), 30, "a restart dated before the start")
        var watch = MicrophoneOffWatch()
        XCTAssertFalse(watch.shouldSpeak(line, secondsSinceStart: since(restart.addingTimeInterval(21), started, restart), microphoneShared: false))
        XCTAssertTrue(watch.shouldSpeak(line, secondsSinceStart: since(restart.addingTimeInterval(900), started, restart), microphoneShared: false))
    }

    /// The marker is found in the bytes as QEMU wrote them, however the
    /// reads cut them, and once.
    func testTheMarkerIsFoundAcrossReads() {
        let bytes = Data((line + "\n").utf8)
        XCTAssertTrue(MicrophoneMarkerScan().sees(bytes))
        for cut in 1..<bytes.count {
            let scan = MicrophoneMarkerScan()
            let first = scan.sees(bytes.prefix(cut))
            let second = scan.sees(bytes.suffix(from: cut))
            XCTAssertTrue(first != second, "cut at \(cut): found once, in the read where it ends")
            XCTAssertFalse(scan.sees(Data("usb-camera: the camera is off\n".utf8)), "cut at \(cut): not found again")
        }
        let scan = MicrophoneMarkerScan()
        XCTAssertFalse(scan.sees(Data("audio: Could not create a backend for voice `dac'\n".utf8)), "the playing side's line")
        XCTAssertTrue(scan.sees(Data("noise\n\(line)\n\(line)\n".utf8)), "two in one read are one sighting")
        XCTAssertTrue(scan.sees(bytes), "and a later one is seen again")
        // Bytes that aren't text on their own don't hide it.
        var broken = Data([0xE2, 0x82])
        broken.append(bytes)
        XCTAssertTrue(MicrophoneMarkerScan().sees(broken))
    }
}

// MARK: - #1.7: the time sent to the guest is read when it is sent

final class Audit10GuestAgentTests: XCTestCase {
    /// A stand-in agent that answers the sync and guest-set-time. The
    /// commands must be made only after it has had the sync.
    func testCommandsAreMadeAfterTheSyncIsAnswered() throws {
        let path = "/tmp/avm-qga-a10-\(getpid()).sock"
        unlink(path)
        let server = socket(AF_UNIX, SOCK_STREAM, 0)
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        _ = withUnsafeMutableBytes(of: &address.sun_path) { buffer in path.utf8CString.withUnsafeBytes { buffer.copyMemory(from: $0) } }
        XCTAssertEqual(withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(server, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }, 0)
        XCTAssertEqual(listen(server, 1), 0)
        defer { Darwin.close(server); unlink(path) }

        let received = Locked<[String]>([])
        let agent = Thread {
            let client = accept(server, nil, nil)
            defer { Darwin.close(client) }
            var buffer = [UInt8](repeating: 0, count: 4096)
            var text = ""
            func reply(_ line: String) { let b = Array((line + "\n").utf8); _ = write(client, b, b.count) }
            while true {
                let n = read(client, &buffer, buffer.count)
                if n <= 0 { return }
                text += String(decoding: buffer[0..<n], as: UTF8.self)
                while let newline = text.firstIndex(of: "\n") {
                    let line = String(text[..<newline]); text.removeSubrange(...newline)
                    received.mutate { $0.append(line) }
                    if line.contains("guest-sync"), let id = line.split(separator: ":").last?.filter(\.isNumber) {
                        // A slow agent: the time must be read after this.
                        Thread.sleep(forTimeInterval: 0.3)
                        reply(#"{"return": \#(id)}"#)
                    } else if line.contains("guest-set-time") {
                        reply(#"{"return": {}}"#)
                    }
                }
            }
        }
        agent.start()
        let asked = Date()
        let syncSeenWhenMade = Locked<Bool?>(nil)
        let madeAt = Locked<Date?>(nil)
        let replies = try GuestAgent.run(socketPath: path, making: {
            syncSeenWhenMade.mutate { $0 = received.value.contains { $0.contains("guest-sync") } }
            madeAt.mutate { $0 = Date() }
            return [GuestAgent.setTimeCommand()]
        })
        XCTAssertEqual(replies, [#"{"return": {}}"#])
        XCTAssertEqual(syncSeenWhenMade.value, true, "the commands were made before the agent had the sync")
        XCTAssertGreaterThanOrEqual(try XCTUnwrap(madeAt.value).timeIntervalSince(asked), 0.25, "the time was read before the slow sync was answered")
        // No agent is an error in this form too, and nothing is made for it.
        let madeForNoAgent = Locked<Bool>(false)
        XCTAssertThrowsError(try GuestAgent.run(socketPath: "/tmp/avm-no-such-agent.sock", timeout: 1, making: {
            madeForNoAgent.mutate { $0 = true }
            return [GuestAgent.setTimeCommand()]
        }))
        XCTAssertFalse(madeForNoAgent.value)
    }
}
