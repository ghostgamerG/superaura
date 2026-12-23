import SwiftUI

struct SupportView: View {
    let onContinue: () -> Void
    @State private var supported: Bool? = nil

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: supported == true ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                .font(.system(size: 64))
                .foregroundColor(supported == true ? .green : .red)
                .modifier(Pulse(color: supported == true ? .green : .red))
            Text(supported == nil ? "CHECKING DEVICE" : (supported == true ? "DEVICE SUPPORTED" : "UNSUPPORTED DEVICE"))
                .font(.system(size: 19, weight: .heavy))
                .foregroundColor(supported == nil ? .white : (supported == true ? .green : .red))

            VStack(spacing: 9) {
                row("Device", DeviceInfo.model)
                row("iOS", DeviceInfo.ios)
                row("Status", supported == nil ? "..." : (supported == true ? "VERIFIED" : "BLOCKED"))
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

struct AuthView: View {
    let onSuccess: () -> Void
    @State private var key = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "key.fill")
                .font(.system(size: 56)).foregroundColor(neon)
                .modifier(Pulse(color: neon))
            Text("ENTER YOUR KEY").font(.system(size: 18, weight: .heavy))
            TextField("", text: $key)
                .autocorrectionDisabled()
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5)))
            if let e = error {
                Text(e).font(.system(size: 12)).foregroundColor(.red)
            }
            Button {
                guard !busy else { return }
                busy = true; error = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                    busy = false
                    if key.count >= 8 { onSuccess() } else { error = "Invalid key" }
                }
            } label: {
                HStack(spacing: 8) {
                    if busy { ProgressView().tint(.white) }
                    Text(busy ? "VERIFYING" : "VERIFY").font(.system(size: 15, weight: .heavy))
                }
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.purple.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon, lineWidth: 1.5))
            }
            .buttonStyle(PressStyle())
            Spacer()
        }
        .padding(.horizontal, 24)
    }
}
