// DiskBusy.swift
// Guest House — accessible virtual machines
//
// The machines whose disk Guest House itself is writing to while they are
// stopped (2026-12-09, tenth audit #1.5): Check the Disk's repair, a
// restore point being saved or deleted, and Settings Save making the disk
// larger or adding the second drive. Each ran in a Task guarded only by
// its own view's flag, so the hourly backup could copy a disk part way
// through a repair and call the copy whole, Delete could move the folder
// to the Trash under the work, and Start could open the disk in the middle
// of it. Export, Duplicate, the backup, Delete and Start ask here first.
//
// A restore and a reinstall keep their own sets (RestorePoints.restoringIDs,
// WindowsReinstall.preparing), which the same callers also read.

import Foundation

@MainActor enum DiskBusy {
    static var ids: Set<UUID> = []
    static func contains(_ id: UUID) -> Bool { ids.contains(id) }

    /// How many pieces of work hold each machine: two on one machine (a
    /// repair still running when a restore point is saved) leave it marked
    /// until the last has ended.
    private static var holds: [UUID: Int] = [:]

    /// Marks `id` busy. Every mark needs its unmark, on every way out:
    /// `defer { DiskBusy.unmark(id) }` straight after, or `during`.
    static func mark(_ id: UUID) {
        holds[id, default: 0] += 1
        ids.insert(id)
    }

    static func unmark(_ id: UUID) {
        let left = (holds[id] ?? 1) - 1
        if left > 0 {
            holds[id] = left
        } else {
            holds[id] = nil
            ids.remove(id)
        }
    }

    /// Marks `id` for as long as `work` runs, however it ends.
    static func during<T>(_ id: UUID, _ work: @MainActor () async throws -> T) async rethrows -> T {
        mark(id)
        defer { unmark(id) }
        return try await work()
    }
}
