import AVFoundation

/// 59 public domain melodies, played by a small synthesizer. Works with no subscription and no network.
@MainActor
final class BuiltInTunes: MusicSource {
    struct Score: Decodable, Sendable {
        let id, title, genre, tone, key: String
        let year, bpm, transpose: Int
        let aka: [String]
        let bars: [Double]
        let length: Double
        let notes: [[Double]] // start, length (both in beats), MIDI pitch
    }

    /// Only used by Random: the melodies are far too old for the real genres.
    static let groups = ["Kids", "Classical", "Anthems", "Folk", "Holiday", "Party"]

    let tunes: [Tune]
    private let scores: [String: Score]
    private let engine = AVAudioEngine(), node = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: Double(Synth.rate), channels: 1)!

    init() {
        let url = Bundle.main.url(forResource: "songs", withExtension: "json")!
        let list = try! JSONDecoder().decode([Score].self, from: Data(contentsOf: url))
        scores = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        tunes = list.map { s in
            let n = Array(s.notes.prefix(9))
            var contour: [[Double]] = []
            for i in 1..<n.count {
                let step: Double = n[i][2] - n[i - 1][2], ratio: Double = n[i][1] / n[i - 1][1]
                contour.append([step, log2(ratio)])
            }
            return Tune(id: s.id, title: s.title, genre: s.genre, year: s.year, aka: s.aka, contour: contour)
        }
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
    }

    func songs(for mix: SongMix) async throws -> [Tune] {
        tunes.filter { mix.genres.isEmpty || mix.genres.contains($0.genre) }
    }
    func lookalikes(for tune: Tune, in pool: [Tune]) async -> [Tune] { tunes }
    func prepare(_ tune: Tune) async throws {}

    func play(_ tune: Tune, clip: Double?, part: SongPart) async throws -> SongPart {
        stop()
        // These melodies open with their best known line, so the chorus is the start.
        let part = part == .chorus ? .start : part
        guard let score = scores[tune.id] else { return part }
        let samples = await Task.detached(priority: .userInitiated) { Synth.render(score, clip: clip, part: part) }.value
        try Task.checkCancellation()
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        buffer.frameLength = buffer.frameCapacity
        samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
        try AVAudioSession.sharedInstance().setCategory(.playback)
        try AVAudioSession.sharedInstance().setActive(true)
        if !engine.isRunning { try engine.start() }
        node.scheduleBuffer(buffer, at: nil, options: clip == nil ? .loops : [], completionHandler: nil)
        node.play()
        return part
    }
    func stop() { node.stop() }
}

enum Synth {
    static let rate: Float = 22050
    private static let tau = Float.pi * 2

    /// Harmonics (multiple, level), attack seconds, decay seconds (0 holds the note).
    private static func tone(_ name: String) -> (h: [(Float, Float)], attack: Float, decay: Float) {
        switch name {
        case "bell": ([(1, 1), (3, 0.22), (5.4, 0.07)], 0.004, 0.55)
        case "pluck": ([(1, 1), (2, 0.35), (3, 0.2), (4, 0.08)], 0.003, 0.28)
        case "organ": ([(1, 0.9), (2, 0.45), (4, 0.18)], 0.03, 0)
        case "flute": ([(1, 1), (2, 0.14), (3, 0.05)], 0.05, 0)
        case "brass": ([(1, 0.8), (2, 0.45), (3, 0.3), (4, 0.18), (5, 0.1)], 0.03, 0)
        default: ([(1, 1), (2, 0.4), (3, 0.15), (4, 0.06)], 0.004, 0.4)
        }
    }

    private static func add(_ out: inout [Float], tone name: String, pitch: Double, at start: Double, length: Double, level: Float) {
        let t = tone(name), hz = Float(440 * pow(2, (pitch - 69) / 12))
        let seconds = Float(length) + (t.decay > 0 ? 0.35 : 0), from = Int(start * Double(rate)), n = Int(seconds * rate)
        guard from < out.count, n > 0 else { return }
        for i in 0..<min(n, out.count - from) {
            let s = Float(i) / rate
            var env: Float = min(1, s / t.attack)
            env *= min(1, (seconds - s) / 0.04)
            if t.decay > 0 { env *= exp(-s / t.decay) }
            var v: Float = 0
            for (m, l) in t.h {
                let phase: Float = (hz * m * s).truncatingRemainder(dividingBy: 1)
                v += sin(phase * tau) * l
            }
            out[from + i] += v * env * level
        }
    }

    /// Whichever of the three basic chords fits each bar's melody best.
    private static func chords(_ s: BuiltInTunes.Score) -> [(beat: Double, beats: Double, notes: [Int])] {
        let (root, minor): (Int, Bool) = switch s.key { case "F": (5, false); case "G": (7, false); case "D": (2, false); case "m": (9, true); case "c": (0, true); default: (0, false) }
        let third = minor ? 3 : 4
        let sets = [[0, third, 7], [5, 5 + third, 12], [7, 11, 14]].map { $0.map { ($0 + root) % 12 } }
        return s.bars.indices.compactMap { i in
            let a = s.bars[i], b = i + 1 < s.bars.count ? s.bars[i + 1] : s.length
            let inside = s.notes.filter { $0[0] >= a - 1e-6 && $0[0] < b - 1e-6 }
            guard !inside.isEmpty else { return nil }
            let fit: [Double] = sets.enumerated().map { k, chord in
                var total: Double = k == 0 ? 0.3 : 0
                for n in inside where chord.contains(Int(n[2]) % 12) { total += n[1] * (abs(n[0] - a) < 0.01 ? 1.6 : 1) }
                return total
            }
            return (a, b - a, sets[fit.firstIndex(of: fit.max()!)!])
        }
    }

    /// A bar to drop in at, with enough notes inside the clip to give the player a chance.
    static func dropIn(_ s: BuiltInTunes.Score, clip: Double, last: Bool = false) -> Double {
        let beats = clip * Double(s.bpm) / 60
        let options = s.bars.filter { b in s.length - b >= beats && s.notes.contains { abs($0[0] - b) < 0.01 } }
            .map { b in (b, s.notes.filter { $0[0] >= b - 1e-6 && $0[0] < b + beats }.count) }
        let good = options.filter { $0.1 >= 4 }
        let most = options.map(\.1).max() ?? 0
        let best = good.isEmpty ? options.filter { $0.1 == most } : good
        return (last ? best.max { $0.0 < $1.0 } : best.randomElement())?.0 ?? s.notes[0][0]
    }

    static func render(_ s: BuiltInTunes.Score, clip: Double?, part: SongPart) -> [Float] {
        let spb = 60 / Double(s.bpm), first = s.notes[0][0]
        let from = part == .random || part == .ending ? dropIn(s, clip: clip ?? 3, last: part == .ending) : first
        let seconds = clip ?? (s.length - from + 0.5) * spb
        var out = [Float](repeating: 0, count: max(1, Int(seconds * Double(rate))))
        // Lap twice so a clip near the end of a short tune wraps round to its beginning.
        for lap in 0..<(clip == nil ? 1 : 3) {
            let shift = Double(lap) * (s.length + 0.5) - from
            for n in s.notes where n[0] + shift >= -1e-6 {
                add(&out, tone: s.tone, pitch: n[2] + Double(s.transpose), at: (n[0] + shift) * spb, length: n[1] * spb, level: 0.24)
            }
            for c in chords(s) where c.beat + shift >= -1e-6 {
                let bass = 36 + (c.notes[0] + s.transpose + 120) % 12
                add(&out, tone: "pluck", pitch: Double(bass), at: (c.beat + shift) * spb, length: c.beats * spb * 0.8, level: 0.2)
                for p in c.notes {
                    add(&out, tone: "piano", pitch: Double(48 + (p + s.transpose + 120) % 12), at: (c.beat + shift + (c.beats >= 2 ? 1 : c.beats / 2)) * spb, length: spb * 0.8, level: 0.05)
                }
            }
        }
        let fade = min(out.count, Int(0.015 * rate))
        for i in 0..<fade { out[out.count - 1 - i] *= Float(i) / Float(fade) }
        for i in out.indices { out[i] = tanh(out[i]) }
        return out
    }
}
