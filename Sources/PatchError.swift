import Foundation

enum PatchError: LocalizedError {
    case container(String)
    case write(String)

    var short: String {
        switch self {
        case .container: return "CONTAINER"
        case .write: return "WRITE"
        }
    }

    var errorDescription: String? {
        switch self {
        case .container(let s): return "container: " + s
        case .write(let s): return "write: " + s
        }
    }
}