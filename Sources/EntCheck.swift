import Foundation
import Security

enum EntCheck {
    static func summary() -> String {
        guard let task = SecTaskCreateFromSelf(nil) else { return "no-task" }
        let keys = ["com.apple.mobile.MobileHouseArrest", "get-task-allow", "application-identifier"]
        var parts: [String] = []
        for k in keys {
            let v = SecTaskCopyValueForEntitlement(task, k as CFString, nil)
            if let b = v as? Bool { parts.append("\(k)=\(b ? 1 : 0)") }
            else if let s = v as? String { parts.append("\(k)=\(s)") }
            else { parts.append("\(k)=nil") }
        }
        return parts.joined(separator: " ")
    }
}