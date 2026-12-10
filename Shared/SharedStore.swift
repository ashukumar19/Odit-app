import Foundation
import SwiftData

enum SharedStore {
    static let groupID = "group.com.ashukumar.Odit"   // must match Step 6

    static let container: ModelContainer = {
        guard let groupURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: groupID) else {
            fatalError("App Group missing. Check Signing & Capabilities.")
        }
        let storeURL = groupURL.appending(path: "Odit.store")
        copyOldStore(to: storeURL)
        return try! ModelContainer(for: Expense.self,
                                   configurations: ModelConfiguration(url: storeURL))
    }()

    /// One-time copy of the old database. The old files are left untouched as a backup.
    private static func copyOldStore(to newURL: URL) {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: newURL.path) else { return }
        let oldURL = URL.applicationSupportDirectory.appending(path: "default.store")
        guard fm.fileExists(atPath: oldURL.path) else { return }
        for suffix in ["", "-wal", "-shm"] {
            try? fm.copyItem(at: URL(fileURLWithPath: oldURL.path + suffix),
                             to: URL(fileURLWithPath: newURL.path + suffix))
        }
    }
}
