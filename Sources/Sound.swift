import UIKit
import AVFoundation

final class Sound {
    static let shared = Sound()
    private let engine = AVAudioEngine()

    var enabled: Bool {
        get { UserDefaults.standard.object(forKey: Obf.kSound) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kSound) }
    }

    var game: String {
        get { UserDefaults.standard.string(forKey: Obf.kGame) ?? "th" }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kGame) }
    }

    func toggle(on: Bool) {
        UIImpactFeedbackGenerator(style: on ? .medium : .light).impactOccurred()
        guard enabled else { return }
        play(on ? 1180 : 720)
    }

    private func play(_ freq: Double) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let sr = 44100.0
            let dur = 0.05
            let frames = AVAudioFrameCount(sr * dur)
            guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1),
                  let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frames),
                  let ch = buf.floatChannelData?[0] else { return }
            buf.frameLength = frames
            for i in 0..<Int(frames) {
                let t = Double(i) / sr
                ch[i] = Float(sin(2 * .pi * freq * t) * exp(-t * 60) * 0.2)
            }

            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: fmt)
            try engine.start()
            node.scheduleBuffer(buf, at: nil, options: []) {
                DispatchQueue.main.asyncAfter(deadline: .now() + dur + 0.03) {
                    node.stop()
                    self.engine.detach(node)
                    self.engine.stop()
                }
            }
            node.play()
        } catch { }
    }
}

