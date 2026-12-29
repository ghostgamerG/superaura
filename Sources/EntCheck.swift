import Foundation
import Darwin

enum EntCheck {
    static func summary() -> String {
        guard let h = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_NOW) else { return "no-sec" }
        typealias CreateFn = @convention(c) (CFAllocator?) -> UnsafeMutableRawPointer?
        typealias CopyFn = @convention(c) (UnsafeMutableRawPointer, CFString, UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFTypeRef?
        guard let cp = dlsym(h, "SecTaskCreateFromSelf"), let vp = dlsym(h, "SecTaskCopyValueForEntitlement") else { return "no-sym" }
        let create = unsafeBitCast(cp, to: CreateFn.self)
        let copy = unsafeBitCast(vp, to: CopyFn.self)
        guard let task = create(kCFAllocatorDefault) else { return "no-task" }
        var out: [String] = []
        for k in ["com.apple.mobile.MobileHouseArrest", "get-task-allow", "application-identifier"] {
            guard let v = copy(task, k as CFString, nil) else { out.append("\(k)=nil"); continue }
            if CFGetTypeID(v) == CFBooleanGetTypeID() {
                out.append("\(k)=\(CFBooleanGetValue((v as! CFBoolean)) ? 1 : 0)")
            } else if CFGetTypeID(v) == CFStringGetTypeID() {
                out.append("\(k)=\(v as! String)")
            } else {
                out.append("\(k)=other")
            }
        }
        return out.joined(separator: " ")
    }
}