import Foundation
import CryptoKit

enum Patch {
    static var bundle: String {
        Sound.shared.game == "max" ? "com.dts.freefiremax" : "com.dts.freefireth"
    }

    private static var rootCache: [String: String] = [:]

    static func backupDir() -> String {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("backup", isDirectory: true).path
    }

    static func digest(_ d: Data) -> String {
        SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined()
    }

    static func digestFile(_ p: String) -> String? {
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: p)) else { return nil }
        return digest(d)
    }

    static func hasTx(_ f: Feature) -> Bool {
        guard let rel = f.rel else { return false }
        return TxStore.find(bundle, rel) != nil
    }

    static func resolveRel(_ rel: String, root: String) -> String {
        let fm = FileManager.default
        if fm.fileExists(atPath: root + "/" + rel) { return rel }
        let dir = (rel as NSString).deletingLastPathComponent
        let name = (rel as NSString).lastPathComponent
        let parent = root + "/" + dir
        let names = (try? fm.contentsOfDirectory(atPath: parent)) ?? []
        if names.isEmpty { return rel }
        let variants = [name.replacingOccurrences(of: "~3D", with: "="),
                        name.replacingOccurrences(of: "=", with: "~3D")]
        for v in variants where names.contains(v) {
            return dir.isEmpty ? v : dir + "/" + v
        }
        let base = name.components(separatedBy: ".").first ?? name
        let pref = names.filter { $0.hasPrefix(base + ".") }
        if pref.count == 1 { return dir.isEmpty ? pref[0] : dir + "/" + pref[0] }
        return rel
    }

    private static func resolveOnce(bundle: String, rel: String) async -> (String?, String) {
        await withCheckedContinuation { (cont: CheckedContinuation<(String?, String), Never>) in
            var done = false
            let lock = NSLock()
            func finish(_ v: (String?, String)) {
                lock.lock(); defer { lock.unlock() }
                if done { return }
                done = true
                cont.resume(returning: v)
            }
            Task.detached(priority: .userInitiated) {
                var e: NSString?
                let r = SPContainer.dataPath(forBundle: bundle, rel: rel, error: &e)
                finish((r, (e as String?) ?? "nil"))
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + 9) { finish((nil, "resolve timeout")) }
        }
    }

    private static func resolveRoot(bundle: String, rel: String) async -> (String?, String) {
        var last: (String?, String) = (nil, "nil")
        for _ in 0..<2 {
            let r = await resolveOnce(bundle: bundle, rel: rel)
            if r.0 != nil { return r }
            last = r
        }
        return last
    }

    static func apply(_ f: Feature) async throws {
        Task { await API.shared.clientLog("APY", "\(f.id)") }
        guard let rel0 = f.rel else { throw PatchError.container("no rel") }
        var root = rootCache[bundle]
        if root == nil || !FileManager.default.fileExists(atPath: root!) { root = nil }
        if root == nil {
            let rr = await resolveRoot(bundle: bundle, rel: rel0)
            guard let r0 = rr.0 else {
                await API.shared.clientLog("CTFAIL", rr.1)
                throw PatchError.container(rr.1)
            }
            rootCache[bundle] = r0
            root = r0
        }
        guard let root = root else { throw PatchError.container("no root") }
        await API.shared.clientLog("CTOK", root + " :: " + rel0)
        let docs = root + "/Documents"
        let dcount = ((try? FileManager.default.contentsOfDirectory(atPath: docs)) ?? []).count
        await API.shared.clientLog("DOCS", "n=\(dcount) \(docs)")
        if dcount == 0 { throw PatchError.container("Documents missing in \(root)") }

        let rel = resolveRel(rel0, root: root)
        let dir = (rel as NSString).deletingLastPathComponent
        let parent = root + "/" + dir
        let names = (try? FileManager.default.contentsOfDirectory(atPath: parent)) ?? []
        await API.shared.clientLog("LSDIR", "n=\(names.count) :: " + names.prefix(10).joined(separator: "|"))
        if rel != rel0 { await API.shared.clientLog("RELMAP", rel) }

        let pexists = FileManager.default.fileExists(atPath: parent)
        await API.shared.clientLog("PARENT", "\(pexists) \(dir)")
        let dest = root + "/" + rel
        let data = try await API.shared.download(feature: f.id, expected: f.sha256)
        let fm = FileManager.default
        try fm.createDirectory(atPath: (dest as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try fm.createDirectory(atPath: backupDir(), withIntermediateDirectories: true)

        let existing = TxStore.find(bundle, rel0)
        let bk = backupDir() + "/" + bundle + "__" + rel0.replacingOccurrences(of: "/", with: "~")
        var origDigest = existing?.originalDigest ?? ""
        var origExisted = existing?.originalExisted ?? false

        if existing == nil {
            origExisted = fm.fileExists(atPath: dest)
            if origExisted {
                let orig = (try? Data(contentsOf: URL(fileURLWithPath: dest))) ?? Data()
                origDigest = digest(orig)
                try? fm.removeItem(atPath: bk)
                try orig.write(to: URL(fileURLWithPath: bk))
                if !fm.fileExists(atPath: bk) { throw PatchError.write("backup failed \(rel)") }
            }
        }

        do {
            try data.write(to: URL(fileURLWithPath: dest))
        } catch {
            throw PatchError.write("\((error as NSError).code) \(rel)")
        }

        let back = digestFile(dest) ?? ""
        if back != digest(data) { throw PatchError.write("verify \(rel)") }

        TxStore.put(PatchTx(bundle: bundle, root: root, rel: rel0, resolved: rel, backup: bk,
                            originalDigest: origDigest, replacementDigest: back,
                            originalExisted: origExisted, createdAt: Date().timeIntervalSince1970))
        if TxStore.find(bundle, rel0) == nil { throw PatchError.write("tx not saved") }
    }

    static func restore(_ f: Feature) throws {
        guard let rel0 = f.rel else { return }
        Task { await API.shared.clientLog("RST", rel0) }
        guard let tx = TxStore.find(bundle, rel0) else {
            throw PatchError.container("no transaction \(rel0)")
        }
        let fm = FileManager.default
        var croot = rootCache[bundle] ?? tx.root
        if !FileManager.default.fileExists(atPath: croot) {
            var ce: NSString?
            if let r = SPContainer.dataPath(forBundle: bundle, rel: rel0, error: &ce) { croot = r; rootCache[bundle] = r }
        }
        let dest = croot + "/" + tx.resolved
        let cur = digestFile(dest) ?? ""
        if !cur.isEmpty, cur != tx.replacementDigest {
            Task { await API.shared.clientLog("RSTCHG", tx.resolved) }
            try? fm.removeItem(atPath: tx.backup + ".game")
            try? fm.copyItem(atPath: dest, toPath: tx.backup + ".game")
        }
        if tx.originalExisted, !fm.fileExists(atPath: tx.backup) {
            throw PatchError.write("backup missing")
        }
        if tx.originalExisted {
            let want = (try? Data(contentsOf: URL(fileURLWithPath: tx.backup))) ?? Data()
            try? fm.removeItem(atPath: dest)
            do {
                try want.write(to: URL(fileURLWithPath: dest))
            } catch {
                throw PatchError.write("restore \((error as NSError).code)")
            }
            if (digestFile(dest) ?? "") != tx.originalDigest {
                throw PatchError.write("restore verify")
            }
        } else {
            try? fm.removeItem(atPath: dest)
        }
        try? fm.removeItem(atPath: tx.backup)
        TxStore.drop(bundle, rel0)
        Task { await API.shared.clientLog("RSTOK", rel0) }
    }
}