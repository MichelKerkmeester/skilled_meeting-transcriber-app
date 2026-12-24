// ───────────────────────────────────────────────────────────────
// MODULE: Chime Synth
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Sounds.swift lines 242-376
import Foundation

/// Builds the overlay chimes from simple additive tones, so the chimes need no bundled audio files.
enum ChimeSynth {
    enum Voice: Equatable, Sendable {
        case bell, marimba, harp, bowl, arcade, glass, rhodes

        /// Each partial is a frequency multiple, a loudness and how fast it fades relative to the base note.
        var partials: [(Double, Double, Double)] {
            switch self {
            case .bell: return [(1, 1, 1), (2, 0.5, 1.6), (3, 0.25, 2.2), (4.2, 0.15, 3), (5.4, 0.08, 4)]
            case .marimba: return [(1, 1, 1), (4, 0.35, 3), (9.2, 0.08, 6)]
            case .harp: return [(1, 1, 1), (2, 0.3, 1.5), (3, 0.12, 2.2)]
            case .bowl: return [(1, 1, 1), (1.003, 0.8, 1), (2.71, 0.4, 1.4), (5.15, 0.15, 2)]
            case .arcade: return [(1, 1, 1), (3, 0.33, 1), (5, 0.2, 1), (7, 0.14, 1)]
            case .glass: return [(1, 1, 1), (2.76, 0.3, 1.8), (5.4, 0.1, 3)]
            case .rhodes: return [(1, 1, 1), (2, 0.35, 1.8), (3, 0.1, 2.6), (7, 0.04, 5)]
            }
        }
    }

    struct Note: Equatable, Sendable {
        let freq: Double
        let at: Double
        let decay: Double
        var amp = 1.0
    }

    struct Preset: Equatable, Sendable {
        let name: String
        let voice: Voice
        let notes: [Note]
    }

    /// The chimes' names, readable without touching an audio session.
    static var presetNames: [String] { presets.map(\.name) }

    static let presets: [Preset] = [
        Preset(name: "Chime", voice: .bell, notes: [
            Note(freq: 659.25, at: 0, decay: 0.7), Note(freq: 987.77, at: 0.16, decay: 0.9),
        ]),
        Preset(name: "Bells", voice: .bell, notes: [
            Note(freq: 1046.5, at: 0, decay: 0.6), Note(freq: 1318.5, at: 0.12, decay: 0.6),
            Note(freq: 1568, at: 0.24, decay: 0.6), Note(freq: 2093, at: 0.36, decay: 1.0),
        ]),
        Preset(name: "Doorbell", voice: .bell, notes: [
            Note(freq: 659.25, at: 0, decay: 1.0), Note(freq: 523.25, at: 0.55, decay: 1.3),
        ]),
        Preset(name: "Marimba", voice: .marimba, notes: [
            Note(freq: 523.25, at: 0, decay: 0.25), Note(freq: 659.25, at: 0.11, decay: 0.25),
            Note(freq: 783.99, at: 0.22, decay: 0.25), Note(freq: 1046.5, at: 0.33, decay: 0.45),
        ]),
        Preset(name: "Harp", voice: .harp, notes: [261.63, 329.63, 392, 523.25, 659.25, 783.99, 1046.5]
            .enumerated().map { Note(freq: $1, at: Double($0) * 0.065, decay: 0.9, amp: 0.7) }),
        Preset(name: "Crystal", voice: .glass, notes: [
            Note(freq: 1760, at: 0, decay: 0.5, amp: 0.8), Note(freq: 2217.5, at: 0.09, decay: 0.5, amp: 0.7),
            Note(freq: 2637, at: 0.18, decay: 0.9, amp: 0.6),
        ]),
        Preset(name: "Singing bowl", voice: .bowl, notes: [Note(freq: 220, at: 0, decay: 1.8)]),
        Preset(name: "Neon arp", voice: .arcade, notes: [523.25, 659.25, 783.99, 1046.5, 1318.5]
            .enumerated().map { Note(freq: $1, at: Double($0) * 0.075, decay: $0 == 4 ? 0.35 : 0.12, amp: 0.45) }),
        Preset(name: "Terminal", voice: .arcade, notes: [
            Note(freq: 880, at: 0, decay: 0.04, amp: 0.45), Note(freq: 880, at: 0.13, decay: 0.04, amp: 0.45),
            Note(freq: 1760, at: 0.26, decay: 0.09, amp: 0.35),
        ]),
        Preset(name: "Shimmer", voice: .glass, notes: [1318.5, 1760, 2349.3, 2637]
            .enumerated().map { Note(freq: $1, at: Double($0) * 0.08, decay: 0.8, amp: 0.5) }),
        Preset(name: "Rhodes", voice: .rhodes, notes: [
            Note(freq: 349.23, at: 0, decay: 1.1, amp: 0.6), Note(freq: 440, at: 0.03, decay: 1.1, amp: 0.5),
            Note(freq: 523.25, at: 0.06, decay: 1.1, amp: 0.5), Note(freq: 659.25, at: 0.09, decay: 1.1, amp: 0.45),
            Note(freq: 587.33, at: 0.5, decay: 1.4, amp: 0.55),
        ]),
        Preset(name: "Page bell", voice: .bell, notes: [
            Note(freq: 1567.98, at: 0, decay: 0.9, amp: 0.7), Note(freq: 2093, at: 0.07, decay: 0.7, amp: 0.3),
        ]),
        Preset(name: "Arcade", voice: .arcade, notes: [
            Note(freq: 987.77, at: 0, decay: 0.05, amp: 0.5), Note(freq: 1318.5, at: 0.08, decay: 0.25, amp: 0.5),
        ]),
        Preset(name: "Beacon", voice: .glass, notes: [
            Note(freq: 880, at: 0, decay: 0.9, amp: 0.6), Note(freq: 880, at: 0.6, decay: 0.5, amp: 0.3),
            Note(freq: 1318.5, at: 1.0, decay: 1.0, amp: 0.45),
        ]),
    ]

    /// The short sound for the moment a meeting starts, per designed theme. It is not a picker choice.
    static let starts: [String: Preset] = [
        "aurora": Preset(name: "start", voice: .bell, notes: [2093, 2637, 3136].enumerated()
            .map { Note(freq: $1, at: Double($0) * 0.05, decay: 0.7, amp: 0.5) }),
        "synthwave": Preset(name: "start", voice: .arcade, notes: [261.63, 392, 523.25, 783.99]
            .map { Note(freq: $0, at: 0, decay: 0.5, amp: 0.35) }),
        "paper": Preset(name: "start", voice: .marimba, notes: [
            Note(freq: 110, at: 0, decay: 0.18), Note(freq: 220, at: 0, decay: 0.08, amp: 0.4),
        ]),
        "terminal": Preset(name: "start", voice: .arcade, notes: [
            Note(freq: 1760, at: 0, decay: 0.05, amp: 0.4), Note(freq: 2349.3, at: 0.09, decay: 0.12, amp: 0.4),
        ]),
        "zen": Preset(name: "start", voice: .bowl, notes: [Note(freq: 330, at: 0, decay: 1.6, amp: 0.8)]),
        "space": Preset(name: "start", voice: .glass, notes: [440, 659.25, 880, 1318.5, 1760].enumerated()
            .map { Note(freq: $1, at: Double($0) * 0.06, decay: 0.6, amp: 0.45) }),
        "lofi": Preset(name: "start", voice: .rhodes, notes: [392, 493.88, 587.33, 739.99]
            .enumerated().map { Note(freq: $1, at: Double($0) * 0.02, decay: 1.2, amp: 0.5) }),
        "molten": Preset(name: "start", voice: .marimba, notes: [196, 261.63, 329.63, 392].enumerated()
            .map { Note(freq: $1, at: Double($0) * 0.04, decay: 0.4, amp: 0.6) }),
        "silk": Preset(name: "start", voice: .harp, notes: [1046.5, 783.99, 659.25, 523.25].enumerated()
            .map { Note(freq: $1, at: Double($0) * 0.07, decay: 1.0, amp: 0.6) }),
        "nebula": Preset(name: "start", voice: .glass, notes: [1046.5, 1318.5, 1567.98, 2093]
            .map { Note(freq: $0, at: 0, decay: 1.4, amp: 0.35) }),
        "inkwash": Preset(name: "start", voice: .bowl, notes: [Note(freq: 523.25, at: 0, decay: 0.9, amp: 0.7)]),
    ]

    static let sampleRate = 44_100.0

    /// Renders a preset to 16-bit mono WAV data at 44.1 kHz.
    static func wav(for preset: Preset) -> Data {
        let length = (preset.notes.map { $0.at + $0.decay * 6 }.max() ?? 1) + 0.05
        var samples = [Double](repeating: 0, count: Int(length * sampleRate))

        for note in preset.notes {
            let start = Int(note.at * sampleRate)
            guard start >= 0, start < samples.count else { continue }
            for (mult, amp, fade) in preset.voice.partials {
                let freq = note.freq * mult
                guard freq > 0, freq < sampleRate / 2 else { continue }
                let decay = note.decay / fade
                let w = 2 * Double.pi * freq / sampleRate
                for i in 0..<(samples.count - start) {
                    let t = Double(i) / sampleRate
                    let attack = min(1, t / 0.004)
                    let env = attack * exp(-t / decay)
                    if env < 0.0005 && t > 0.01 { break }
                    samples[start + i] += sin(w * Double(i)) * amp * env * note.amp
                }
            }
        }

        let peak = samples.map(abs).max() ?? 1
        let gain = peak > 0 ? 0.8 / peak : 0
        var data = Data()
        func append<T: FixedWidthInteger>(_ v: T) {
            withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) }
        }
        let bytes = UInt32(samples.count * 2)
        data.append(contentsOf: Array("RIFF".utf8))
        append(36 + bytes)
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(1))
        append(UInt32(sampleRate))
        append(UInt32(sampleRate * 2))
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: Array("data".utf8))
        append(bytes)
        for sample in samples {
            append(Int16(max(-1, min(1, sample * gain)) * 32_000))
        }
        return data
    }
}
