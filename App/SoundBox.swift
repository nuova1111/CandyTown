import Foundation
import AVFoundation

final class SoundBox {
    static let shared = SoundBox()
    private var players: [AVAudioPlayer] = []

    private init() {
        let session = AVAudioSession.sharedInstance()
        _ = try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        _ = try? session.setActive(true)
    }

    func playPop() {
        play(notes: [880.0], noteDuration: 0.09)
    }

    func playHonk() {
        play(notes: [440.0, 440.0], noteDuration: 0.11)
    }

    func playChime() {
        play(notes: [523.25, 659.25, 783.99, 1046.5], noteDuration: 0.10)
    }

    private func play(notes: [Double], noteDuration: Double) {
        guard let data = makeWAV(notes: notes, noteDuration: noteDuration) else { return }
        guard let player = try? AVAudioPlayer(data: data) else { return }
        player.volume = 0.32
        _ = player.prepareToPlay()
        player.play()
        players.append(player)
        if players.count > 8 {
            players.removeFirst(players.count - 8)
        }
    }

    private func makeWAV(notes: [Double], noteDuration: Double) -> Data? {
        let sampleRate = 22050
        let perNote = Int(Double(sampleRate) * noteDuration)
        guard perNote > 0, !notes.isEmpty else { return nil }
        var samples: [Int16] = []
        samples.reserveCapacity(perNote * notes.count)
        for note in notes {
            for i in 0..<perNote {
                let t = Double(i) / Double(sampleRate)
                let attack = min(1.0, Double(i) / 160.0)
                let release = max(0.0, 1.0 - Double(i) / Double(perNote))
                let wave = sin(2.0 * Double.pi * note * t)
                let harmonic = 0.25 * sin(4.0 * Double.pi * note * t)
                let value = (wave + harmonic) * attack * release * 0.55
                let clamped = max(-1.0, min(1.0, value))
                samples.append(Int16(clamped * 32000.0))
            }
        }
        var data = Data()
        func appendString(_ text: String) {
            data.append(contentsOf: Array(text.utf8))
        }
        func appendUInt32(_ value: UInt32) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { buffer in
                buffer.forEach { data.append($0) }
            }
        }
        func appendUInt16(_ value: UInt16) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { buffer in
                buffer.forEach { data.append($0) }
            }
        }
        let dataSize = UInt32(samples.count * 2)
        appendString("RIFF")
        appendUInt32(36 + dataSize)
        appendString("WAVE")
        appendString("fmt ")
        appendUInt32(16)
        appendUInt16(1)
        appendUInt16(1)
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(sampleRate * 2))
        appendUInt16(2)
        appendUInt16(16)
        appendString("data")
        appendUInt32(dataSize)
        for sample in samples {
            var v = sample.littleEndian
            withUnsafeBytes(of: &v) { buffer in
                buffer.forEach { data.append($0) }
            }
        }
        return data
    }
}

final class Narrator {
    static let shared = Narrator()
    private let synthesizer = AVSpeechSynthesizer()

    private init() {
        let session = AVAudioSession.sharedInstance()
        _ = try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        _ = try? session.setActive(true)
    }

    func say(_ text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = 0.46
        utterance.pitchMultiplier = 1.18
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }
}