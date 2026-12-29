import SwiftUI
import CryptoKit

final class Meter: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    let update: (String) -> Void
    init(_ update: @escaping (String) -> Void) { self.update = update }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten n: Int64, totalBytesExpectedToWrite total: Int64) {
        let label = total > 0 ? "Downloading \(min(99, Int(Double(n) / Double(total) * 100)))/100%" : "Downloading…"
        DispatchQueue.main.async { self.update(label) }
    }
}

@MainActor final class Vault: ObservableObject {
    static let shared = Vault()
    @Published var active = Set<String>()
    @Published var pending = Set<String>()
    @Published var labels = [String:String]()
    private var jobs = [String:UUID]()
    private func path(_ id: String) -> URL {
        let name = SHA256.hash(data: Data(id.utf8)).map { String(format: "%02x", $0) }.joined()
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Downloads").appendingPathComponent(name)
    }
    func read(_ id: String) {
        guard !pending.contains(id) else { return }
        if FileManager.default.fileExists(atPath: path(id).path) {
            active.insert(id)
            labels[id] = "Downloaded"
        } else { active.remove(id); labels[id] = nil }
    }
    func change(_ fid: String, _ id: String) {
        guard pending.insert(id).inserted else { return }
        let url = path(id)
        let job = UUID()
        jobs[id] = job
        let session = API.shared.token
        let removing = active.contains(id)
        labels[id] = removing ? "Removing…" : "Downloading 0/100%"
        Task {
            defer { pending.remove(id); jobs[id] = nil }
            do {
                if removing {
                    try FileManager.default.removeItem(at: url)
                    active.remove(id)
                    labels[id] = nil
                } else {
                    let meter = Meter { [weak self] label in
                        if self?.jobs[id] == job { self?.labels[id] = label }
                    }
                    let (tmp, hash) = try await API.shared.download(feature: fid, progress: meter)
                    defer { try? FileManager.default.removeItem(at: tmp) }
                    try await Task.detached {
                        let fm = FileManager.default
                        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                        let staging = url.deletingLastPathComponent().appendingPathComponent(job.uuidString)
                        defer { try? fm.removeItem(at: staging) }
                        try fm.copyItem(at: tmp, to: staging)
                        let file = try FileHandle(forReadingFrom: staging)
                        defer { try? file.close() }
                        var digest = SHA256()
                        while let chunk = try file.read(upToCount: 262144), !chunk.isEmpty { digest.update(data: chunk) }
                        let actual = digest.finalize().map { String(format: "%02x", $0) }.joined()
                        guard actual == hash, !session.isEmpty, API.shared.token == session,
                              (Session.expiry ?? .distantPast) > Date() else { throw APIError.hashMismatch }
                        try fm.moveItem(at: staging, to: url)
                    }.value
                    active.insert(id)
                    labels[id] = "Downloaded"
                }
                Sound.shared.toggle(on: !removing)
            } catch { labels[id] = "Failed · Retry" }
        }
    }
}
