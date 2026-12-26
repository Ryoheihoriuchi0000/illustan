import AVFoundation

/// Reads a word or a sentence aloud with the voice built into iOS.
/// Loading a voice can take very long, so everything runs on its own queue and never holds up the screen.
final class Speech: @unchecked Sendable {
    static let shared = Speech()
    private let queue = DispatchQueue(label: "speech", qos: .userInitiated)
    private var synth: AVSpeechSynthesizer?       // only touched on the queue
    private var voice: AVSpeechSynthesisVoice?    // only touched on the queue
    private let lock = NSLock()
    private var latest = 0

    /// Loads the voice before the first word needs it.
    private init() {
        queue.async { [self] in
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .mixWithOthers)
            voice = AVSpeechSynthesisVoice(language: "en-US")
            synth = AVSpeechSynthesizer()
        }
    }
    private func next() -> Int { lock.withLock { latest += 1; return latest } }
    private func isLatest(_ n: Int) -> Bool { lock.withLock { latest == n } }

    func say(_ text: String) {
        let n = next()
        queue.async { [self] in
            guard isLatest(n) else { return }  // a newer word was asked for while the voice was loading
            synth?.stopSpeaking(at: .immediate)
            let u = AVSpeechUtterance(string: text.replacingOccurrences(of: "*", with: ""))
            u.voice = voice
            u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
            synth?.speak(u)
        }
    }
    func stop() {
        _ = next()
        queue.async { [self] in _ = synth?.stopSpeaking(at: .immediate) }
    }
}
