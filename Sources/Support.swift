import SwiftUI

struct SupportView: View {
    let onContinue: () -> Void
    @State private var supported: Bool? = nil

    private var appVer: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "-"
    }
    private var appBuild: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "-"
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: supported == true ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                .font(.system(size: 64))
                .foregroundColor(supported == true ? .green : .red)
                .modifier(Pulse(color: supported == true ? .green : .red))
            Text(supported == nil ? "CHECKING VERSION" : (supported == true ? "VERSION VERIFIED" : "UNSUPPORTED VERSION"))
                .font(.system(size: 19, weight: .heavy))
                .foregroundColor(supported == nil ? .white : (supported == true ? .green : .red))

            VStack(spacing: 9) {
                row("App", appVer + " (" + appBuild + ")")
                row("Device", DeviceInfo.model)
                row("iOS", DeviceInfo.ios)
                row("Status", supported == nil ? "..." : (supported == true ? "OK" : "BLOCKED"))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.7)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke((supported == true ? Color.green : .red).opacity(0.5)))

            if supported == true {
                Button { onContinue() } label: {
                    Text("CONTINUE").font(.system(size: 15, weight: .heavy))
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.purple.opacity(0.7)))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon, lineWidth: 1.5))
                }
                .buttonStyle(PressStyle())
            } else if supported == false {
                Text("Supported: iOS 15.0-17.9, 18.0-18.9, 26.0-26.9")
                    .font(.system(size: 12)).foregroundColor(.gray)
                Button { check() } label: {
                    Text("RETRY").font(.system(size: 14, weight: .heavy))
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon, lineWidth: 1.5))
                }
                .buttonStyle(PressStyle())
            }
            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear(perform: check)
    }

    func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 13)).foregroundColor(.gray)
            Spacer()
            Text(v).font(.system(size: 13, weight: .bold))
        }
    }

    func check() {
        supported = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { supported = DeviceInfo.supported }
    }
}