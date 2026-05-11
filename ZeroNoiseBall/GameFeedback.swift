import AudioToolbox
import AVFoundation
import UIKit

/// Звук и вибрация по настройкам (`AppStorageKeys`).
/// Бандл: `theme.mp3` — фон (луп), `vin.mp3` — победа, `button.mp3` — короткие события (клавиша). Без файла — системный щелчок.
@MainActor
final class GameFeedback {
    static let shared = GameFeedback()

    private enum Bundled {
        static let themeLoop = "theme"
        static let victory = "vin"
        static let button = "button"
    }

    private var ambientPlayer: AVAudioPlayer?
    private var sessionConfigured = false
    /// Разовые `AVAudioPlayer` нужно удерживать в памяти до конца трека — иначе объект сразу освобождается и звука нет.
    private struct RetainedOneShot {
        let id: UUID
        let player: AVAudioPlayer
    }

    private var retainedOneShots: [RetainedOneShot] = []

    private init() {}

    // MARK: - Session / ambient

    func configureAudioSessionIfNeeded() {
        guard !sessionConfigured else { return }
        sessionConfigured = true
        let session = AVAudioSession.sharedInstance()
        do {
            /// `.playback` + `mixWithOthers`: фон (theme) и короткие FX (button / vin) одновременно слышны.
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true, options: [])
        } catch {
            sessionConfigured = false
        }
    }

    /// Фон: луп `theme.mp3` (или запасной `znb_ambient_loop`), громкость — слайдер *Background noise level*.
    func syncAmbientLoop(shouldPlay: Bool) {
        configureAudioSessionIfNeeded()
        let vol = Self.bgVolume()
        if !shouldPlay || vol < 0.001 {
            ambientPlayer?.stop()
            ambientPlayer = nil
            return
        }
        if ambientPlayer == nil {
            let url = Self.bundleURL(base: Bundled.themeLoop, exts: ["mp3"])
                ?? Self.bundleURL(base: "znb_ambient_loop", exts: ["m4a", "caf", "wav"])
            guard let url else { return }
            do {
                let p = try AVAudioPlayer(contentsOf: url)
                p.numberOfLoops = -1
                p.volume = vol
                p.prepareToPlay()
                p.play()
                ambientPlayer = p
            } catch {
                ambientPlayer = nil
            }
        } else {
            ambientPlayer?.volume = vol
            if !(ambientPlayer?.isPlaying ?? false) {
                ambientPlayer?.play()
            }
        }
    }

    func refreshAmbientVolumeFromSettings() {
        ambientPlayer?.volume = Self.bgVolume()
    }

    func stopAmbientLoop() {
        ambientPlayer?.stop()
        ambientPlayer = nil
    }

    // MARK: - FX (громкость — слайдер «Effect volume»)

    /// Звук нажатия по кнопкам и плашкам UI (`button.mp3`).
    func playButtonTap() {
        playFx(base: Bundled.button, fallbackSystemSound: 1104)
    }

    /// Хаптик при старте матча из контроллера (звук клавиши — в `Button` на арене / результатах).
    func playSessionStartHapticsOnly() {
        hapticMelting()
    }

    func playCaptureStarted() {
        playFx(base: Bundled.button, fallbackSystemSound: 1104)
        hapticMelting()
    }

    func playCaptureSecured() {
        playFx(base: Bundled.button, fallbackSystemSound: 1520)
        hapticSeizure()
    }

    func playThawWarningBegan() {
        playFx(base: Bundled.button, fallbackSystemSound: 1053)
        hapticBreakdown()
    }

    func playDefrostToMoving() {
        playFx(base: Bundled.button, fallbackSystemSound: 1054)
        hapticBreakdown()
    }

    func playVictory() {
        playFx(base: Bundled.victory, fallbackSystemSound: 1025)
        hapticSeizure()
    }

    func playEntropyStep() {
        playFx(base: Bundled.button, fallbackSystemSound: 1103)
        hapticMelting()
    }

    func playReFreezeFromBlink() {
        playFx(base: Bundled.button, fallbackSystemSound: 1105)
        hapticSeizure()
    }

    // MARK: - Private

    private func playFx(base: String, fallbackSystemSound: SystemSoundID) {
        let v = Self.fxVolume()
        guard v > 0.001 else { return }
        configureAudioSessionIfNeeded()
        if let url = Self.bundleURL(base: base, exts: ["mp3", "m4a", "caf", "wav"]) {
            do {
                let p = try AVAudioPlayer(contentsOf: url)
                p.volume = v
                p.prepareToPlay()
                let id = UUID()
                retainedOneShots.append(RetainedOneShot(id: id, player: p))
                let releaseAfter = max(p.duration, 0.12) + 0.08
                p.play()
                Task { @MainActor [id] in
                    let ns = UInt64(min(releaseAfter, 120) * 1_000_000_000)
                    try? await Task.sleep(nanoseconds: ns)
                    retainedOneShots.removeAll { $0.id == id }
                }
                if retainedOneShots.count > 32 {
                    retainedOneShots.removeFirst(retainedOneShots.count - 32)
                }
            } catch {
                AudioServicesPlaySystemSound(fallbackSystemSound)
            }
        } else {
            AudioServicesPlaySystemSound(fallbackSystemSound)
        }
    }

    private static func bundleURL(base: String, exts: [String]) -> URL? {
        for ext in exts {
            if let u = Bundle.main.url(forResource: base, withExtension: ext) { return u }
        }
        return nil
    }

    private static func fxVolume() -> Float {
        Float(clamp01(UserDefaults.standard.double(forKey: AppStorageKeys.settingsFxVolume)))
    }

    private static func bgVolume() -> Float {
        Float(clamp01(UserDefaults.standard.double(forKey: AppStorageKeys.settingsBgNoise)))
    }

    private static func clamp01(_ x: Double) -> Double {
        min(1, max(0, x))
    }

    private func hapticSeizure() {
        guard UserDefaults.standard.bool(forKey: AppStorageKeys.settingsVibSeizure) else { return }
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred()
    }

    private func hapticBreakdown() {
        guard UserDefaults.standard.bool(forKey: AppStorageKeys.settingsVibBreakdown) else { return }
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        g.impactOccurred()
    }

    private func hapticMelting() {
        guard UserDefaults.standard.bool(forKey: AppStorageKeys.settingsVibMelting) else { return }
        let g = UIImpactFeedbackGenerator(style: .soft)
        g.prepare()
        g.impactOccurred()
    }
}
