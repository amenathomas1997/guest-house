// LinuxISODownload.swift
// Guest House — accessible virtual machines
//
// The setup wizard's "Download Linux…" (2026-10-30, the user's request: to
// get Windows and Linux from the wizard; Windows already has its sheet,
// ISODownloadView). Ubuntu, Debian and Fedora publish their installers
// openly, so Guest House downloads the one chosen itself, from the distribution's
// own server:
//   - It finds the current file in the release's folder (the newest point
//     release, 26.04.1 rather than 26.04), so nothing here goes stale with
//     each one.
//   - It says how far along it is every 10 percent, and on request.
//   - It checks the file against the SHA-256 list the distribution
//     publishes beside it, and a mismatch is never offered.
//   - It saves into Downloads, and a copy already there that checks out is
//     used as it is.
//   - It picks the file as the new machine's installer.
// The releases are the ones Guest House's unattended installs are proven on:
// Ubuntu 26.04, Debian's current stable and Fedora 44, and since
// 2026-10-30 Kali Linux's current release (2026.3 when added),
// AlmaLinux and Rocky Linux 10 (10.2), and openSUSE Tumbleweed's current
// snapshot (20261020 when added).

import SwiftUI
import AppKit
import CryptoKit
import Combine

// MARK: - The downloader

@MainActor
final class LinuxISODownloader: NSObject, ObservableObject {

    enum Distribution: String, CaseIterable, Identifiable {
        // Kali Linux, AlmaLinux, Rocky Linux and openSUSE Tumbleweed
        // (2026-10-30, the user's request), each from its own server and
        // checked against its own published SHA-256 list, like the first
        // three.
        case ubuntu, debian, fedora, kali, almalinux, rocky, opensuse

        var id: Self { self }

        var title: String {
            switch self {
            case .ubuntu: return "Ubuntu Desktop"
            case .debian: return "Debian"
            case .fedora: return "Fedora"
            case .kali: return "Kali Linux"
            case .almalinux: return "AlmaLinux"
            case .rocky: return "Rocky Linux"
            case .opensuse: return "openSUSE Tumbleweed"
            }
        }

        /// For the list: what it is, and how big.
        var detail: String {
            switch self {
            case .ubuntu: return "Ubuntu 26.04, the whole desktop on the installer: about 4 gigabytes."
            case .debian: return "Debian's current release, a small installer that downloads the desktop while it installs: about 700 megabytes."
            case .fedora: return "Fedora 44 Workstation, a small installer that downloads the desktop while it installs: about 1.2 gigabytes."
            case .kali: return "Kali Linux's current release with the GNOME desktop and Kali's default tools, a small installer that downloads them while it installs: about 600 megabytes."
            case .almalinux: return "AlmaLinux 10, Server with GUI (the GNOME desktop), a small installer that downloads the rest while it installs: about 1.1 gigabytes."
            case .rocky: return "Rocky Linux 10, Server with GUI (the GNOME desktop), a small installer that downloads the rest while it installs: about 1.1 gigabytes."
            case .opensuse: return "openSUSE Tumbleweed with the GNOME desktop, a small installer that downloads the rest while it installs: about 450 megabytes."
            }
        }

        var folder: URL {
            switch self {
            case .ubuntu: return URL(string: "https://cdimage.ubuntu.com/releases/26.04/release/")!
            case .debian: return URL(string: "https://cdimage.debian.org/debian-cd/current/arm64/iso-cd/")!
            case .fedora: return URL(string: "https://dl.fedoraproject.org/pub/fedora/linux/releases/44/Everything/aarch64/iso/")!
            // Kali's "current" folder always holds its newest release.
            case .kali: return URL(string: "https://cdimage.kali.org/current/")!
            case .almalinux: return URL(string: "https://repo.almalinux.org/almalinux/10/isos/aarch64/")!
            case .rocky: return URL(string: "https://download.rockylinux.org/pub/rocky/10/isos/aarch64/")!
            // Tumbleweed for ARM lives in openSUSE's ports tree.
            case .opensuse: return URL(string: "https://download.opensuse.org/ports/aarch64/tumbleweed/iso/")!
            }
        }

        /// The installer's file name in the folder's listing.
        var filePattern: String {
            switch self {
            case .ubuntu: return #"ubuntu-26\.04(\.\d+)?-desktop-arm64\.iso"#
            case .debian: return #"debian-\d+\.\d+\.\d+-arm64-netinst\.iso"#
            case .fedora: return #"Fedora-Everything-netinst-aarch64-44-[\d.]+\.iso"#
            case .kali: return #"kali-linux-\d{4}\.\d+[a-z]?-installer-netinst-arm64\.iso"#
            // The numbered file, not "10-latest", so the file's name says
            // which point release it is.
            case .almalinux: return #"AlmaLinux-10\.\d+-aarch64-boot\.iso"#
            case .rocky: return #"Rocky-10\.\d+-aarch64-boot\.iso"#
            // The dated snapshot, not "Current", for the same reason.
            case .opensuse: return #"openSUSE-Tumbleweed-NET-aarch64-Snapshot\d{8}-Media\.iso"#
            }
        }

        /// The list of SHA-256 sums in the same folder, for the installer
        /// named `file`.
        func checksumPattern(for file: String) -> String {
            switch self {
            case .ubuntu, .debian, .kali: return #"SHA256SUMS"#
            case .fedora: return #"Fedora-Everything-44-[\d.]+-aarch64-CHECKSUM"#
            // Exactly CHECKSUM: Rocky's folder also has one per file
            // (Rocky-10.2-aarch64-boot.iso.CHECKSUM) and its .asc.
            case .almalinux, .rocky: return #"(?<![\w.-])CHECKSUM(?![\w.])"#
            // openSUSE publishes one list per file, beside it.
            case .opensuse: return NSRegularExpression.escapedPattern(for: file + ".sha256") + #"(?![\w.])"#
            }
        }
    }

    enum Phase: Equatable {
        case idle
        case finding
        case downloading
        case verifying
        case finished(URL)
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle {
        // Awake while it works (2026-11-10, audit of that day #11).
        didSet {
            switch phase {
            case .idle, .finished, .failed: KeepAwake.end("linux-download")
            default: KeepAwake.begin("linux-download", reason: "a download for a new machine")
            }
        }
    }
    @Published private(set) var distribution: Distribution = .ubuntu
    @Published private(set) var received: Int64 = 0
    @Published private(set) var expected: Int64 = 0
    /// Picks the checked file as the installer: set by the setup wizard,
    /// so a download that ends with this window closed picks itself too.
    var onReady: ((URL) -> Void)?

    private var session: URLSession?
    private var task: URLSessionDownloadTask?
    private var fileName = ""
    private var expectedHash = ""
    private var lastTenth = 0

    var isBusy: Bool {
        switch phase {
        case .finding, .downloading, .verifying: return true
        default: return false
        }
    }

    var spokenProgress: String {
        switch phase {
        case .finding: return "Finding \(distribution.title)'s current installer."
        case .downloading:
            guard expected > 0 else { return "\(distribution.title): \(Self.size(received)) so far." }
            return "\(distribution.title): \(Int(Double(received) / Double(expected) * 100)) percent, \(Self.size(received)) of \(Self.size(expected))."
        // 2026-12-09, WCAG audit F19 and words 9 (3.1.3, 3.1.5): in this
        // file "checksum" is said in plain words, or explained where it
        // stays, and a file's name is shown and not spoken: a synthesizer
        // read "ubuntu-26.04-desktop-arm64.iso" piece by piece.
        case .verifying: return "Checking that \(distribution.title)'s installer arrived undamaged."
        case .finished(let url): return "Ready: \(url.lastPathComponent)."
        case .failed(let message): return message
        case .idle: return ""
        }
    }

    static func size(_ bytes: Int64) -> String {
        let gb = Double(bytes) / 1_000_000_000
        return gb >= 1 ? String(format: "%.1f gigabytes", gb) : "\(Int((Double(bytes) / 1_000_000).rounded())) megabytes"
    }

    // MARK: Starting and stopping

    func start(_ chosen: Distribution) {
        guard !isBusy else { return }
        distribution = chosen
        received = 0
        expected = 0
        lastTenth = 0
        phase = .finding
        Announcer.shared.announce("Finding \(chosen.title)'s current installer.", tone: .info)
        job = Task {
            do {
                try await find()
            } catch {
                guard !Task.isCancelled else { return }
                fail("Guest House couldn't find \(chosen.title)'s installer. Reason: \(error.localizedDescription) Check the Mac's internet connection, then try again.")
            }
        }
    }

    /// What's finding or checking the file (2026-11-01 audit): Cancel left
    /// it running, and a cancelled download could carry on and be chosen.
    private var job: Task<Void, Never>?

    func cancel() {
        guard isBusy else { return }
        job?.cancel()
        job = nil
        task?.cancel()
        task = nil
        session?.invalidateAndCancel()
        session = nil
        phase = .idle
        Announcer.shared.announce("The \(distribution.title) download is cancelled.", tone: .info)
    }

    private func fail(_ message: String) {
        phase = .failed(message)
        AVMLog.write("Linux download: \(message)")
        Announcer.shared.announce(message, tone: .failure)
    }

    // MARK: Finding the file and its checksum

    /// The distribution's folder and what it lists. Fedora's pinned release
    /// moves to the archive some time after the next one is out (2026-11-01
    /// audit), and then the newest release stands in for it.
    private func folderAndListing() async throws -> (URL, String) {
        let pinned = distribution.folder
        do {
            return (pinned, try await Self.text(at: pinned))
        } catch where distribution == .fedora && !Task.isCancelled {
            let releases = URL(string: "https://dl.fedoraproject.org/pub/fedora/linux/releases/")!
            let numbers = Self.matches(#"[0-9]+(?=/")"#, in: try await Self.text(at: releases)).compactMap(Int.init)
            guard let newest = numbers.max() else { throw error }
            let folder = releases.appendingPathComponent("\(newest)/Everything/aarch64/iso/")
            AVMLog.write("Linux download: Fedora's usual folder didn't answer; using release \(newest)")
            return (folder, try await Self.text(at: folder))
        }
    }

    private func find() async throws {
        let (folder, listing) = try await folderAndListing()
        try Task.checkCancellation()
        let names = Self.matches(distribution.filePattern, in: listing)
        guard let name = names.max(by: { $0.compare($1, options: .numeric) == .orderedAscending }) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "Its folder lists no installer."])
        }
        guard let sumsName = Self.matches(distribution.checksumPattern(for: name), in: listing).max(by: { $0.compare($1, options: .numeric) == .orderedAscending }) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "Its maker's server lists no checksum, the number a download is checked by."])
        }
        let sums = try await Self.text(at: folder.appendingPathComponent(sumsName))
        try Task.checkCancellation()
        guard let hash = Self.hash(of: name, in: sums) else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSLocalizedDescriptionKey: "Its maker's list of checksums, the numbers a download is checked by, has no line for \(name)."])
        }
        fileName = name
        expectedHash = hash
        let destination = Self.downloads.appendingPathComponent(name)
        // One already downloaded is used, once it checks out.
        if FileManager.default.fileExists(atPath: destination.path) {
            AVMLog.write("Linux download: \(name) is in Downloads already; checking it")
            await verify(destination, alreadyThere: true)
            return
        }
        AVMLog.write("Linux download: \(folder.appendingPathComponent(name).absoluteString)")
        let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        self.session = session
        let task = session.downloadTask(with: folder.appendingPathComponent(name))
        self.task = task
        phase = .downloading
        resumes = 0
        Announcer.shared.announce("Downloading \(distribution.title)'s installer from \(folder.host ?? "its maker"). Guest House says how far along it is every 10 percent.", tone: .info)
        task.resume()
    }

    private static var downloads: URL {
        FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
    }

    private static func text(at url: URL) async throws -> String {
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse, userInfo: [NSLocalizedDescriptionKey: "\(url.host ?? "The server") answered \(http.statusCode)."])
        }
        return String(decoding: data, as: UTF8.self)
    }

    static func matches(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return Array(Set(regex.matches(in: text, range: range).compactMap { Range($0.range, in: text).map { String(text[$0]) } }))
    }

    /// The SHA-256 for `name`, from either form a distribution publishes:
    /// "hash  name" or "hash *name" (Debian, Ubuntu, Kali, openSUSE), or
    /// "SHA256 (name) = hash" (Fedora, AlmaLinux, Rocky). The line must
    /// name the file itself (2026-10-30): in Kali's list the installer's
    /// .torrent, whose name contains the installer's, is listed too.
    static func hash(of name: String, in sums: String) -> String? {
        for line in sums.split(separator: "\n").map(String.init) where names(name, line) {
            let hex = matches("[0-9a-fA-F]{64}", in: line)
            if let first = hex.first { return first.lowercased() }
        }
        return nil
    }

    /// True when a checksum line is for `name` itself: "… name",
    /// "…*name" or "(name)", not a longer name that starts with it.
    static func names(_ name: String, _ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasSuffix(" " + name) || trimmed.hasSuffix("*" + name) || trimmed.contains("(" + name + ")")
    }

    // MARK: Progress and the finished file

    fileprivate func progressed(_ bytes: Int64, of total: Int64) {
        received = bytes
        expected = total
        guard total > 0 else { return }
        let tenth = Int(Double(bytes) / Double(total) * 10)
        if tenth > lastTenth, tenth < 10 {
            lastTenth = tenth
            Announcer.shared.announce(spokenProgress, tone: .info, progress: true)
        }
    }

    /// A download that stopped carries on from where it got to (2026-11-10,
    /// audit of that day #12): any drop, or a minute's stall, at 3 of 4
    /// gigabytes ended it, and the next try began at nothing. Up to five
    /// times, when the server's answer allows it.
    private var resumes = 0
    fileprivate func carryOn(_ session: URLSession, from resumeData: Data?) -> Bool {
        guard phase == .downloading, self.session === session, let resumeData, resumes < 5 else { return false }
        resumes += 1
        AVMLog.write("Linux download: stopped; carrying on from where it got to (time \(resumes) of 5)")
        Announcer.shared.announce("The download stopped. Guest House is carrying on from where it got to.", tone: .info)
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(5 * resumes)) { [weak self] in
            guard let self, self.phase == .downloading, self.session === session else { return }
            let task = session.downloadTask(withResumeData: resumeData)
            self.task = task
            task.resume()
        }
        return true
    }

    fileprivate func downloaded(to temporary: URL?, error: String?) {
        session?.finishTasksAndInvalidate()
        session = nil
        task = nil
        guard phase == .downloading else {   // cancelled meanwhile
            if let temporary { try? FileManager.default.removeItem(at: temporary) }
            return
        }
        guard let temporary else {
            fail("The \(distribution.title) download stopped. Reason: \(error ?? "unknown") Next: try the download again.")
            return
        }
        let destination = Self.downloads.appendingPathComponent(fileName)
        do {
            // To the Trash, never gone for good (2026-11-09, fourth audit
            // #18): the file already there may be the user's.
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.trashItem(at: destination, resultingItemURL: nil)
                Announcer.shared.announce("The earlier copy of the \(distribution.title) installer in Downloads is in the Trash.", tone: .info)
            }
            try FileManager.default.moveItem(at: temporary, to: destination)
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            fail("Guest House couldn't put the download in Downloads. Reason: \(error.localizedDescription)")
            return
        }
        job = Task { await verify(destination, alreadyThere: false) }
    }

    private func verify(_ file: URL, alreadyThere: Bool) async {
        phase = .verifying
        Announcer.shared.announce(spokenProgress, tone: .info)
        let expectedHash = self.expectedHash
        let actual = await Task.detached(priority: .userInitiated) { () -> String? in
            guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
            defer { try? handle.close() }
            var hasher = SHA256()
            while let chunk = try? handle.read(upToCount: 8 << 20), !chunk.isEmpty {
                hasher.update(data: chunk)
            }
            return hasher.finalize().map { String(format: "%02x", $0) }.joined()
        }.value
        guard !Task.isCancelled else { return }
        guard actual == expectedHash else {
            if alreadyThere {
                // An old or broken copy: downloaded afresh in its place. One
                // that can't be removed would be found and checked again
                // forever (2026-11-01 audit).
                AVMLog.write("Linux download: the copy in Downloads didn't match; downloading it again")
                do {
                    try FileManager.default.trashItem(at: file, resultingItemURL: nil)
                    Announcer.shared.announce("The \(distribution.title) installer that was in Downloads is damaged or incomplete, so Guest House moved it to the Trash and is downloading it again.", tone: .info)
                } catch {
                    fail("\(file.lastPathComponent) in Downloads is damaged or incomplete: it doesn't match the checksum, a number \(distribution.title) publishes to check the file by. Guest House couldn't move it to the Trash. Reason: \(error.localizedDescription) Next: move or rename it, then try again.")
                    return
                }
                phase = .finding
                job = Task {
                    do { try await find() } catch { guard !Task.isCancelled else { return }; fail("Guest House couldn't download \(distribution.title). Reason: \(error.localizedDescription) Next: try the download again.") }
                }
            } else {
                try? FileManager.default.removeItem(at: file)
                fail("\(file.lastPathComponent) arrived damaged or incomplete: it didn't match the checksum, a number \(distribution.title) publishes to check the file by. Guest House deleted it. Next: try the download again.")
            }
            return
        }
        phase = .finished(file)
        AVMLog.write("Linux download: \(file.lastPathComponent) matches the SHA-256 published beside it")
        Announcer.shared.announce("\(distribution.title) is downloaded and checked: it arrived undamaged. It's in Downloads, and chosen as the installer.", tone: .success)
        onReady?(file)
    }
}

extension LinuxISODownloader: URLSessionDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                                totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        Task { @MainActor in self.progressed(totalBytesWritten, of: totalBytesExpectedToWrite) }
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        // Moved before returning: the system deletes its file after.
        let kept = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".iso")
        let moved = (try? FileManager.default.moveItem(at: location, to: kept)) != nil
        let status = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? 200
        Task { @MainActor in
            if moved, (200..<300).contains(status) {
                self.downloaded(to: kept, error: nil)
            } else {
                try? FileManager.default.removeItem(at: kept)
                self.downloaded(to: nil, error: moved ? "the server answered \(status)." : "the downloaded file couldn't be kept.")
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error, (error as NSError).code != NSURLErrorCancelled else { return }
        let message = error.localizedDescription
        let resumeData = (error as NSError).userInfo[NSURLSessionDownloadTaskResumeData] as? Data
        Task { @MainActor in
            if self.carryOn(session, from: resumeData) { return }
            self.downloaded(to: nil, error: message)
        }
    }
}

// MARK: - The sheet

/// "Download Linux": the distribution to get, how it's going, and the
/// buttons for each stage. Same rules as the Windows sheet: a heading to
/// land on, Escape and Command-Return for the main buttons.
struct LinuxDownloadView: View {
    @ObservedObject var downloader: LinuxISODownloader
    @State private var choice: LinuxISODownloader.Distribution = .ubuntu
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // 2026-12-09, WCAG audit F10 (1.4.4, 1.4.10): scrolls when it is
        // taller than the screen has room for, with the buttons kept in
        // view (SheetScroll, at the end of this file).
        SheetScroll(minWidth: 480) {
            Text("Download Linux")
                .font(TextSize.font(.title))
                .accessibilityAddTraits(.isHeader)
            // 2026-12-09, WCAG audit F1 (1.4.6): the text's own colour, not
            // grey. F19 (3.1.3): "distribution" said in plain words once,
            // and "checksum" as what it is for.
            Text("Choose a Linux distribution: a version of Linux, such as Ubuntu or Fedora. Guest House downloads its installer from its maker's own server, says how far along it is every 10 percent, checks that it arrived undamaged, and chooses it as the installer. It's saved in Downloads.")
                .fixedSize(horizontal: false, vertical: true)

            // 2026-12-09, WCAG audit F5 (3.3.2, 2.4.6): the group's name,
            // shown. Hidden from VoiceOver, which has it from the group.
            Text("Distribution to download")
                .font(TextSize.font(.headline))
                .accessibilityHidden(true)
            Picker("Distribution to download", selection: $choice) {
                ForEach(LinuxISODownloader.Distribution.allCases) { distribution in
                    Text(distribution.title).tag(distribution)
                }
            }
            .pickerStyle(.radioGroup)
            // Named once, by its title, with the shown label hidden: an
            // accessibilityLabel was added to the title, not put in its place.
            .labelsHidden()
            .disabled(downloader.isBusy)
            Text(choice.detail)
                .font(TextSize.font(.callout))
                .fixedSize(horizontal: false, vertical: true)

            status
        } buttons: {
            buttons
        }
    }

    /// Asks before a download is thrown away (2026-12-09, WCAG audit A2,
    /// criterion 3.3.6): one press of Cancel Download lost gigabytes, with
    /// no question. Return keeps downloading.
    static func confirmCancelDownload(of what: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = "Cancel the \(what) download?"
        alert.informativeText = "What has downloaded so far isn't kept. To use \(what) later, the download starts again from the beginning."
        alert.addButton(withTitle: "Keep Downloading")
        alert.addButton(withTitle: "Cancel Download")
        let cancelled = alert.runModal() == .alertSecondButtonReturn
        AVMLog.write("Guest House: Cancel Download for \(what) \(cancelled ? "confirmed" : "not confirmed; it goes on").")
        return cancelled
    }

    @ViewBuilder
    private var status: some View {
        switch downloader.phase {
        case .idle:
            EmptyView()
        case .finding, .downloading, .verifying:
            HStack(spacing: 10) {
                if downloader.phase == .downloading, downloader.expected > 0 {
                    ProgressView(value: Double(downloader.received), total: Double(downloader.expected))
                        .frame(width: 160)
                } else {
                    ProgressView().controlSize(.small)
                }
                Text(downloader.spokenProgress)
            }
            .accessibilityElement(children: .combine)
            Button("Speak Progress") {
                Announcer.shared.announce(downloader.spokenProgress, tone: .info)
            }
            .keyboardShortcut("p", modifiers: .command)
            .accessibilityHint("Says how far along the download is. Command P.")
        case .finished(let url):
            Text("Ready, and chosen as the installer: \(url.lastPathComponent)")
        case .failed(let message):
            // 2026-12-09, WCAG audit F2 (1.4.3, 1.4.6): the words in the
            // text's own colour with "Error:" shown, as VoiceOver heard it;
            // the red is on a sign beside them.
            SheetError(message: message)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        switch downloader.phase {
        case .idle, .failed:
            Button("Cancel") { dismiss() }
                .keyboardShortcut(.escape, modifiers: [])
            Button("Download \(choice.title)") { downloader.start(choice) }
                .keyboardShortcut(.return, modifiers: .command)
                .accessibilityHint("Downloads the installer, checks it, and chooses it. Command Return.")
        case .finding, .downloading, .verifying:
            Button("Cancel Download") {
                // Finished or failed under the question: nothing to cancel.
                if Self.confirmCancelDownload(of: downloader.distribution.title), downloader.isBusy { downloader.cancel() }
            }
            .accessibilityHint("Asks first. Stops the download; nothing is kept.")
            Button("Keep Downloading in Background") {
                Announcer.shared.announce("Guest House keeps downloading \(downloader.distribution.title), says how far along it is every 10 percent, and chooses it as the installer when it's checked.", tone: .info)
                dismiss()
            }
            .keyboardShortcut(.escape, modifiers: [])
            .accessibilityHint("Closes this window. The download goes on, and the installer is chosen when it's ready. Escape.")
        case .finished:
            Button("Close") { dismiss() }
                .keyboardShortcut(.escape, modifiers: [])
            // 2026-12-09, tenth audit #4.5: another Linux, once one is ready.
            // The list could be changed and nothing started a download,
            // so the only way to a different one was to cancel the wizard.
            if choice != downloader.distribution {
                Button("Download \(choice.title)") { downloader.start(choice) }
                    .keyboardShortcut(.return, modifiers: .command)
                    .accessibilityHint("Downloads the installer, checks it, and chooses it. Command Return.")
            }
        }
    }
}

/// The download with no window (2026-10-30), for a full system test of a
/// Linux install the way a user gets it:
///
///   Guest House.app/Contents/MacOS/Guest House --download-linux ubuntu|debian|fedora|kali|almalinux|rocky|opensuse
///
/// It runs LinuxISODownloader exactly as the setup wizard's Download Linux
/// does, printing each step, and exits 0 with the installer's path as its
/// last line, or 1 with the reason.
@MainActor
enum LinuxDownloadJob {
    static let flag = "--download-linux"

    /// Called first thing at launch; returns only when not asked.
    static func runIfAsked(arguments: [String] = CommandLine.arguments) {
        guard let i = arguments.firstIndex(of: flag) else { return }
        AVMLog.useTestLogFolder()
        Announcer.isMuted = true
        guard arguments.indices.contains(i + 1),
              let distribution = LinuxISODownloader.Distribution(rawValue: arguments[i + 1]) else {
            print("Usage: Guest House \(flag) \(LinuxISODownloader.Distribution.allCases.map(\.rawValue).joined(separator: "|"))")
            exit(64)
        }
        let downloader = LinuxISODownloader()
        var said = ""
        var tenth = -1
        downloader.start(distribution)
        while true {
            RunLoop.main.run(until: Date().addingTimeInterval(1))
            switch downloader.phase {
            case .finished(let url):
                print(url.path)
                exit(0)
            case .failed(let message):
                print("FAILED: \(message)")
                exit(1)
            case .downloading where downloader.expected > 0:
                let now = Int(Double(downloader.received) / Double(downloader.expected) * 10)
                if now != tenth { tenth = now; print(downloader.spokenProgress) }
            default:
                if downloader.spokenProgress != said {
                    said = downloader.spokenProgress
                    print(said)
                }
            }
            fflush(stdout)
        }
    }
}

// MARK: - Sheets at a larger text size (2026-12-09, WCAG audit F10)

/// A sheet's content over its row of buttons. When the content is taller
/// than the screen has room for (a larger text size, a small display), it
/// scrolls and the buttons stay in view; a sheet was as tall as its
/// content, so its end and its buttons were off the screen.
///
/// 2026-12-09, review of the WCAG fixes: once in a scroll area, always in
/// it. It was put into one when it was too tall and taken out again when
/// it fitted: each change made the content anew, so VoiceOver's place and
/// the keyboard's were lost every time a list crossed the line (Bluetooth
/// devices found and lost). A sheet that fits, which is every sheet at the
/// usual text size on a usual display, is not in a scroll area at all, as
/// before the WCAG audit: VoiceOver asks to interact with a scroll area,
/// one step more on every such sheet for the people who use this most.
///
/// Here, in a file the test package also compiles, so it uses nothing but
/// SwiftUI and AppKit; every sheet of the app can use it.
struct SheetScroll<Content: View, Buttons: View>: View {
    let minWidth: CGFloat
    private let content: Content
    private let buttons: Buttons
    /// How tall the content is, once it has been laid out.
    @State private var contentHeight: CGFloat?
    /// Too tall for the room at some point since the sheet opened.
    @State private var scrolls = false
    /// Room round the content inside the scroll area, so a focus ring at
    /// its edge isn't cut. The scroll area reaches the same distance out
    /// of its place, so the content sits where it would with none.
    private let ringRoom: CGFloat = 4

    init(minWidth: CGFloat, @ViewBuilder content: () -> Content, @ViewBuilder buttons: () -> Buttons) {
        self.minWidth = minWidth
        self.content = content()
        self.buttons = buttons()
    }

    /// The most of the screen's height the content takes before it scrolls.
    private var room: CGFloat {
        max(((NSScreen.main?.visibleFrame.height ?? 800) * 0.62).rounded(), 260)
    }

    private var measured: some View {
        VStack(alignment: .leading, spacing: 18) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GeometryReader { geometry in
                Color.clear
                    .onAppear { note(geometry.size.height) }
                    .onChange(of: geometry.size.height) { note($0) }
            })
    }

    /// The content's own height, whatever the scroll area's is. A scroll
    /// bar that appears narrows the text and makes it taller still, so the
    /// two can't chase each other: taller than the room stays taller.
    private func note(_ height: CGFloat) {
        guard height > 0 else { return }
        if let known = contentHeight, abs(known - height) < 0.5 { return }
        contentHeight = height
        if height > room { scrolls = true }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if scrolls {
                ScrollView { measured.padding(ringRoom) }
                    // As tall as the content, and the room at the most.
                    .frame(height: contentHeight.map { min($0, room) + ringRoom * 2 })
                    .frame(maxHeight: room + ringRoom * 2)
                    .padding(-ringRoom)
            } else {
                measured
            }
            SheetButtonRow { buttons }
        }
        .padding(28)
        .frame(minWidth: minWidth)
    }
}

/// A sheet's buttons at its trailing edge, in one row while they fit and
/// on more rows when they don't (a larger text size): in an HStack the
/// row grew wider than the sheet and its buttons were cut.
struct SheetButtonRow: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    private struct Row {
        var items: [(index: Int, size: CGSize)] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if !rows[rows.count - 1].items.isEmpty, rows[rows.count - 1].width + spacing + size.width > width {
                rows.append(Row())
            }
            let last = rows.count - 1
            rows[last].width += (rows[last].items.isEmpty ? 0 : spacing) + size.width
            rows[last].height = max(rows[last].height, size.height)
            rows[last].items.append((index: index, size: size))
        }
        return rows
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let laid = rows(subviews, width: width)
        let widest = laid.map(\.width).max() ?? 0
        let height = laid.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(laid.count - 1, 0))
        // The whole width it is offered, so the buttons sit at its
        // trailing edge.
        return CGSize(width: width.isFinite ? max(width, 0) : widest, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(subviews, width: bounds.width) {
            var x = max(bounds.maxX - row.width, bounds.minX)
            for item in row.items {
                subviews[item.index].place(at: CGPoint(x: x, y: y + (row.height - item.size.height) / 2),
                                           proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }
}

/// A failure, shown (2026-12-09, WCAG audit F2, criteria 1.4.3 and 1.4.6):
/// "Error:" and the words in the text's own colour, where they were red at
/// 3 to 1, and a red warning sign beside them. VoiceOver reads "Error:" and
/// the words, as before; the sign is for the eye alone.
struct SheetError: View {
    let message: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
                .accessibilityHidden(true)
            Text("Error: \(message)")
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Error: \(message)")
        }
    }
}
