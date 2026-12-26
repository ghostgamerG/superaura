import Foundation



enum Patch {
    static var bundle: String {
        Sound.shared.game == "max" ? "com.dts.freefiremax" : "com.dts.freefireth"
    }

    static func backupDir() -> String {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("backup", isDirectory: true).path
    }

    static func apply(_ f: Feature) async throws {
        guard let fileId = f.fileId, let rel = f.rel else { throw PatchError.container("no fileId/rel") }
        var err: NSString?
        guard let root = SPContainer.dataPath(forBundle: bundle, error: &err) else {
            await API.shared.clientLog("CTFAIL", (err as String?) ?? "nil")
            throw PatchError.container((err as String?) ?? "nil")
        }
        await API.shared.clientLog("CTOK", root)

        let dest = root + "/" + rel
        let data = try await API.shared.download(feature: fileId)
        let fm = FileManager.default
        try fm.createDirectory(atPath: (dest as NSString).deletingLastPathComponent,
                               withIntermediateDirectories: true)

        if !(f.addOnly ?? true), fm.fileExists(atPath: dest) {
            let b = backupDir() + "/" + rel.replacingOccurrences(of: "/", with: "~")
            try? fm.createDirectory(atPath: backupDir(), withIntermediateDirectories: true)
            if !fm.fileExists(atPath: b) { try? fm.copyItem(atPath: dest, toPath: b) }
        }

        do {
            try data.write(to: URL(fileURLWithPath: dest))
        } catch {
            throw PatchError.write("\((error as NSError).code) " + dest)
        }
    }

    static func restore(_ f: Feature) {
        guard let rel = f.rel else { return }
        var err: NSString?
        guard let root = SPContainer.dataPath(forBundle: bundle, error: &err) else { return }
        let b = backupDir() + "/" + rel.replacingOccurrences(of: "/", with: "~")
        let dest = root + "/" + rel
        if FileManager.default.fileExists(atPath: b) {
            try? FileManager.default.removeItem(atPath: dest)
            try? FileManager.default.copyItem(atPath: b, toPath: dest)
        }
    }
}


