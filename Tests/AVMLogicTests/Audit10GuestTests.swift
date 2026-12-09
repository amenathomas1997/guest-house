// Audit10GuestTests.swift
// Guest House — accessible virtual machines
//
// Tests for the fixes to the tenth audit (2026-12-09) in the install
// pipelines and what Guest House does inside a machine, as far as they run
// without one: the answer file's bytes scrubbed past another file's
// "<?xml", a Windows user name with a control character refused, every
// quote PowerShell knows doubled in the Install Apps script, a checksum
// that is hexadecimal, Rocky's shared folder service fetched outside /tmp,
// and new Ubuntu machines at QEMU's own sound rate.

import XCTest
import Foundation
@testable import AVMLogic

// MARK: - #3.12 and #3.15: the Windows answer file

final class Audit10GuestAnswerFileTests: XCTestCase {
    /// A "<?xml" with no "</unattend>" in reach ended the whole look, and a
    /// copy of the answer file after it kept its encoded password.
    func testScrubGoesOnPastAnXMLStartWithNoEnd() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("avm-audit10-guest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let image = folder.appendingPathComponent("unattend.img")
        var data = Data("<?xml version=\"1.0\"?><other/>".utf8)
        data.append(Data(repeating: 0x20, count: 1_100_000))
        data.append(Data("<?xml version=\"1.0\"?><unattend><Value>c2VjcmV0</Value></unattend>".utf8))
        data.append(Data("AVMDONE".utf8))
        try data.write(to: image)

        WindowsSetupAnswers.scrubAnswerFileBytes(imagePath: image.path)

        let after = try Data(contentsOf: image)
        XCTAssertEqual(after.count, data.count, "scrubbed in place")
        XCTAssertNil(after.range(of: Data("c2VjcmV0".utf8)), "the copy after the other file's <?xml is gone")
        XCTAssertNil(after.range(of: Data("</unattend>".utf8)))
        XCTAssertNotNil(after.range(of: Data("<other/>".utf8)), "the other file is left as it was")
        XCTAssertNotNil(after.range(of: Data("AVMDONE".utf8)), "and so is what follows")
    }

    /// Found by the backup's live test (2026-12-09): an answer file written
    /// again, shorter, leaves the old one's end behind it with no "<?xml"
    /// of its own, the password's encoding in it. It was never cleared,
    /// and every export and backup of that machine was refused.
    func testScrubClearsAnAnswerFilesEndLeftWithNoStart() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("avm-audit10-guest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let image = folder.appendingPathComponent("unattend.img")
        var data = Data(repeating: 0, count: 512)
        data.append(Data("@echo off\r\nrem a script before it\r\n".utf8))
        data.append(Data(repeating: 0, count: 100))
        data.append(Data("<?xml version=\"1.0\"?><unattend><Value>bmV3</Value></unattend>".utf8))
        data.append(Data("n English value on a machine.\n<Password><Value>b2xk</Value></Password>\n</unattend>".utf8))
        data.append(Data(repeating: 0, count: 300))
        data.append(Data("AVMDONE".utf8))
        try data.write(to: image)

        WindowsSetupAnswers.scrubAnswerFileBytes(imagePath: image.path)

        let after = try Data(contentsOf: image)
        XCTAssertEqual(after.count, data.count, "scrubbed in place")
        XCTAssertNil(after.range(of: Data("bmV3".utf8)), "the whole copy is gone")
        XCTAssertNil(after.range(of: Data("b2xk".utf8)), "and the old one's end")
        XCTAssertNil(after.range(of: Data("</unattend>".utf8)))
        XCTAssertNil(after.range(of: Data("English value".utf8)))
        XCTAssertNotNil(after.range(of: Data("rem a script before it".utf8)), "a file before it, past a zero byte, is left")
        XCTAssertNotNil(after.range(of: Data("AVMDONE".utf8)), "and so is what follows")
    }

    /// The display name was checked, the user name was not, and both go
    /// into the answer file's XML.
    func testAUserNameWithAControlCharacterIsRefused() {
        for name in ["ame\u{7}na", "amena\u{1B}", "a\tb", "\u{1}amena"] {
            XCTAssertEqual(WindowsSetupAnswers.problem(withUserName: name, computerName: nil),
                           "The Windows user name can't contain control characters. Type it again.", name.debugDescription)
        }
        XCTAssertNil(WindowsSetupAnswers.problem(withUserName: "Amena", computerName: nil))
        XCTAssertNil(WindowsSetupAnswers.problem(withUserName: "Amena T", computerName: nil))
    }
}

// MARK: - #2.5: the Install Apps script

final class Audit10GuestInstallAppsTests: XCTestCase {
    private func installer(arguments: String) -> WindowsAppInstaller {
        WindowsAppInstaller(url: URL(string: "https://example.com/a.exe")!, sha256: String(repeating: "A", count: 64),
                            type: "nullsoft", arguments: arguments, successCodes: [0])
    }

    /// Compared byte by byte: Swift's own `contains` takes an apostrophe
    /// and a combining mark after it for one character.
    private func holds(_ script: String, _ text: String) -> Bool {
        Data(script.utf8).range(of: Data(text.utf8)) != nil
    }

    /// PowerShell ends a single-quoted string at any of five characters.
    func testEveryQuotePowerShellKnowsIsDoubled() {
        for quote in ["'", "\u{2018}", "\u{2019}", "\u{201A}", "\u{201B}"] {
            let script = WindowsAppManifest.script(installer(arguments: "/S \(quote); calc"))
            XCTAssertTrue(holds(script, "$args = '/S \(quote)\(quote); calc'\n"), "U+\(String(quote.unicodeScalars.first!.value, radix: 16))")
        }
    }

    /// An apostrophe with a combining mark after it is another character
    /// to Swift, and was left single.
    func testAQuoteUnderACombiningMarkIsDoubled() {
        let script = WindowsAppManifest.script(installer(arguments: "/S '\u{301}; calc"))
        XCTAssertTrue(holds(script, "$args = '/S ''\u{301}; calc'\n"))
        XCTAssertFalse(holds(script, "$args = '/S '\u{301}; calc'\n"))
    }

    func testPlainArgumentsAreAsTheyWere() {
        let script = WindowsAppManifest.script(installer(arguments: "/S /Quiet"))
        XCTAssertTrue(holds(script, "$args = '/S /Quiet'\n"))
        XCTAssertTrue(holds(script, "-Uri 'https://example.com/a.exe' -OutFile"))
    }

    /// Only its length was checked.
    func testAChecksumIsSixtyFourHexadecimalDigits() {
        XCTAssertTrue(WindowsAppManifest.isSHA256(String(repeating: "aB3f", count: 16)))
        XCTAssertFalse(WindowsAppManifest.isSHA256(nil))
        XCTAssertFalse(WindowsAppManifest.isSHA256(String(repeating: "a", count: 63)))
        XCTAssertFalse(WindowsAppManifest.isSHA256(String(repeating: "a", count: 65)))
        XCTAssertFalse(WindowsAppManifest.isSHA256(String(repeating: "g", count: 64)))
        XCTAssertFalse(WindowsAppManifest.isSHA256(String(repeating: "\u{FF11}", count: 64)), "full-width digits")
        XCTAssertFalse(WindowsAppManifest.isSHA256(String(repeating: "a", count: 32) + "\u{2019}" + String(repeating: "a", count: 31)))
        XCTAssertFalse(WindowsAppManifest.isSHA256(String(repeating: "a", count: 63) + "a\u{301}"), "64 characters, 65 code points")

        func yaml(_ sum: String) -> String {
            "Installers:\n- Architecture: x64\n  InstallerType: msi\n  Scope: machine\n  InstallerUrl: https://example.com/a.msi\n  InstallerSha256: \(sum)\n"
        }
        XCTAssertNotNil(WindowsAppManifest.installer(yaml: yaml(String(repeating: "0f", count: 32))))
        XCTAssertNil(WindowsAppManifest.installer(yaml: yaml(String(repeating: "zz", count: 32))))
        XCTAssertNil(WindowsAppManifest.installer(yaml: yaml(String(repeating: "a", count: 32) + "\u{2019}" + String(repeating: "a", count: 31))))
    }
}

// MARK: - #2.3 and #3.13: what the Linux installs write

final class Audit10GuestLinuxScriptTests: XCTestCase {
    /// The key and both packages had fixed names in /tmp, which every
    /// account in the machine can write.
    func testRockysSharedFolderServiceIsFetchedInRootsOwnFolder() {
        let script = UbuntuInstallPipeline.rockyWebDAV
        XCTAssertFalse(script.contains("/tmp/"))
        XCTAssertTrue(script.contains("W=$(mktemp -d /var/lib/avm-webdav.XXXXXX) || return 1"))
        XCTAssertTrue(script.contains("curl -fsSL -o \"$D/$f\" \"$B/$f\" || return 1"))
        // Still a function that returns at the first failed check.
        XCTAssertTrue(script.contains("rpm -K \"$D/$f\" | grep -q 'signatures OK' || return 1"))
        XCTAssertTrue(script.contains(UbuntuInstallPipeline.rockyKeySHA256))
        XCTAssertTrue(script.contains("avm_rocky_webdav || echo"))
        // Its own files and its own folder, and nothing else, removed after.
        XCTAssertTrue(script.contains("rmdir \"$W\""))
        XCTAssertFalse(script.contains("rm -rf"))
    }

    /// QEMU plays every machine at 48,000; 44,100 here had it resample.
    func testANewUbuntuMachineRunsPipeWireAtQEMUsRate() {
        let account = UbuntuAccount(realName: "A", userName: "amena", passwordHash: "$6$a$b", signInAutomatically: false)
        let script = UbuntuInstallPipeline.setupScript(account: account)
        XCTAssertTrue(script.contains("default.clock.rate          = 48000"))
        XCTAssertTrue(script.contains("default.clock.allowed-rates = [ 48000 ]"))
        XCTAssertFalse(script.contains("= 44100"))
        XCTAssertFalse(script.contains("wireplumber.conf.d/50-avm-audio.conf <<"), "the rule 99-avm-sound.conf overrode")
        XCTAssertTrue(script.contains("wireplumber.conf.d/99-avm-sound.conf <<"))
    }
}
