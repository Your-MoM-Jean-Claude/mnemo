import AVFoundation

/// Zvuk hry — bez jediného assetu. Efekty i hudba se syntetizují za běhu
/// (čisté sinusovky s obálkou), takže v repu neleží žádná MP3 a všechno
/// se dá ladit čísly v kódu.
///
/// ## Hudba přes víc telefonů (plán, čeká na síť)
/// Hudba má jeden řídicí parametr `presence` (0…1): jak moc je „kulička tady".
/// Až pojede MultipeerConnectivity, host bude klientům posílat, na čím displeji
/// kulička je, a každý telefon nastaví svou `presence`:
/// - **Hudba jde za kuličkou:** telefon s kuličkou `presence 1`, ostatní 0,2.
/// - **Stereo stůl:** každý telefon hraje svou vrstvu (basy / melodie / pad)
///   a kulička vrstvy prolíná.
/// - **Vtípek:** melodie hraje u náhodného hráče, který kuličku *nemá*.
/// Jedno API, tři režimy — proto je `setPresence` oddělené od `setIntensity`.
final class SoundKit {

    static let shared = SoundKit()

    private let engine = AVAudioEngine()
    private let music = AVAudioPlayerNode()
    private var effectPool: [AVAudioPlayerNode] = []
    private var nextEffect = 0
    private let format: AVAudioFormat
    private var started = false

    /// Napětí hry 0…1 (rychlost kuličky, slow-mo u branky) → hlasitost hudby.
    private var intensity: Float = 0

    /// Jak moc je kulička „na tomhle telefonu" 0…1. Dnes vždy 1 (jeden
    /// telefon); po zapojení sítě viz plán nahoře.
    private var presence: Float = 1

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!

        engine.attach(music)
        engine.connect(music, to: engine.mainMixerNode, format: format)

        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            effectPool.append(node)
        }
    }

    /// Spustí engine a hudební smyčku. Když se zvuk nepovede (zabraný výstup,
    /// CarPlay…), hra běží dál potichu — ticho není důvod spadnout.
    func start() {
        guard !started else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()

            music.volume = 0.2
            music.scheduleBuffer(makeMusicLoop(), at: nil, options: [.loops])
            music.play()
            for node in effectPool { node.play() }
            started = true
        } catch {
            started = false
        }
    }

    // MARK: - Řízení za běhu

    /// Napětí hry (volá render každý snímek). Hudba s ním dýchá.
    func setIntensity(_ value: Float) {
        guard started else { return }
        let clamped = min(1, max(0, value))
        guard abs(clamped - intensity) > 0.02 else { return }
        intensity = clamped
        music.volume = (0.14 + 0.30 * clamped) * presence
    }

    /// Viz plán „hudba přes víc telefonů" v hlavičce.
    func setPresence(_ value: Float) {
        presence = min(1, max(0, value))
        music.volume = (0.14 + 0.30 * intensity) * presence
    }

    // MARK: - Efekty

    /// Tichý tik zdi — výška roste s razancí nárazu, ať zeď „mluví" rychlostí.
    func wallTick(strength: Float) {
        play(tone(from: 900 + Double(strength) * 500, to: 800,
                  duration: 0.035, volume: 0.05 + 0.07 * strength))
    }

    func strokeBounce() {
        play(tone(from: 660, to: 590, duration: 0.09, volume: 0.32))
    }

    /// Kulička se chytla svodu — krátké tmavé nadechnutí.
    func railCatch() {
        play(tone(from: 320, to: 190, duration: 0.12, volume: 0.26))
    }

    /// Výstřel z konce svodu — stoupavý sweep, výška podle rychlosti.
    func railLaunch(speed01: Float) {
        play(tone(from: 240, to: 420 + Double(speed01) * 380,
                  duration: 0.22, volume: 0.4))
    }

    func goal() {
        play(tone(from: 150, to: 68, duration: 0.5, volume: 0.7))
    }

    // MARK: - Syntéza

    /// Krátký tón s klouzavou výškou: rychlý nástup, exponenciální dozvuk.
    private func tone(from startHz: Double, to endHz: Double,
                      duration: Double, volume: Float) -> AVAudioPCMBuffer {
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let left = buffer.floatChannelData![0]
        let right = buffer.floatChannelData![1]
        var phase = 0.0
        let frames = Int(frameCount)

        for i in 0..<frames {
            let t = Double(i) / Double(frames)                        // 0…1
            let hz = startHz + (endHz - startHz) * t
            phase += 2 * .pi * hz / sampleRate
            let envelope = min(1, t * 30) * pow(1 - t, 1.8)           // attack + dozvuk
            let sample = Float(sin(phase) * envelope) * volume
            left[i] = sample
            right[i] = sample
        }
        return buffer
    }

    private func play(_ buffer: AVAudioPCMBuffer) {
        guard started else { return }
        let node = effectPool[nextEffect]
        nextEffect = (nextEffect + 1) % effectPool.count
        node.scheduleBuffer(buffer, at: nil, options: [.interrupts])
    }

    /// Hudební smyčka: pomalé arpeggio v a moll pentatonice + kvinta,
    /// levý kanál nepatrně rozladěný (šířka sterea). Klidné, temné, nepřekáží.
    private func makeMusicLoop() -> AVAudioPCMBuffer {
        let sampleRate = format.sampleRate
        let noteDuration = 0.6
        let notes: [Double] = [110, 164.81, 146.83, 196, 130.81, 164.81, 220, 196]

        let frameCount = AVAudioFrameCount(sampleRate * noteDuration * Double(notes.count))
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let left = buffer.floatChannelData![0]
        let right = buffer.floatChannelData![1]
        for i in 0..<Int(frameCount) {
            left[i] = 0
            right[i] = 0
        }

        let noteFrames = Int(sampleRate * noteDuration)
        for (index, hz) in notes.enumerated() {
            let offset = index * noteFrames
            for i in 0..<noteFrames {
                let t = Double(i) / Double(noteFrames)
                let envelope = pow(sin(.pi * t), 1.5) * 0.2           // měkký zvon
                let time = Double(i) / sampleRate
                let fifth = 0.35 * sin(2 * .pi * hz * 1.5 * time)
                right[offset + i] += Float((sin(2 * .pi * hz * time) + fifth) * envelope)
                left[offset + i] += Float((sin(2 * .pi * hz * 1.003 * time) + fifth) * envelope)
            }
        }
        return buffer
    }
}
