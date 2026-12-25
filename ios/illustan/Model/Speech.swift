import AVFoundation

/// Reads a word or a sentence aloud with the voice built into iOS.
final class Speech {
    static let shared = Speech()
    private let synth = AVSpeechSynthesizer()
    private init() { try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .mixWithOthers) }
    func say(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text.replacingOccurrences(of: "*", with: ""))
        u.voice = AVSpeechSynthesisVoice(language: "en-US")
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        synth.speak(u)
    }
    func stop() { synth.stopSpeaking(at: .immediate) }
}
