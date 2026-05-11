import Combine
import SwiftUI

/// Экран «Арена»: HUD, сессия, кольцо фокуса, итоги.
struct ArenaScreenView: View {
    /// Переход после нажатия "TO BANK" (вкладка лаборатории — "второй экран").
    var onBankToLab: (() -> Void)? = nil
    @StateObject private var game = ArenaGameController()

    @AppStorage(AppStorageKeys.sessionPoints) private var sessionPointsLobby = 0
    @AppStorage(AppStorageKeys.iconsRemaining) private var iconsRemainingLobby = 10
    @AppStorage(AppStorageKeys.iconsTotal) private var iconsTotalSetting = 10
    @AppStorage(AppStorageKeys.entropySegments) private var entropyLobby = 0
    @AppStorage(AppStorageKeys.themeNeonOwned) private var themeNeonOwned = false
    @AppStorage(AppStorageKeys.themeMonoOwned) private var themeMonoOwned = false
    @AppStorage(AppStorageKeys.themeMinimalOwned) private var themeMinimalOwned = true
    @AppStorage(AppStorageKeys.activeVisualTheme) private var activeVisualThemeRaw = ActiveVisualTheme.minimalism.rawValue

    /// Тема с учётом покупок: недоступная выборка падает на сток (`a-*`).
    private var effectiveActiveVisualTheme: ActiveVisualTheme {
        let chosen = ActiveVisualTheme(stored: activeVisualThemeRaw)
        switch chosen {
        case .neon: return themeNeonOwned ? .neon : .standard
        case .monochrome: return themeMonoOwned ? .monochrome : .standard
        case .minimalism: return themeMinimalOwned ? .minimalism : .standard
        case .standard: return .standard
        }
    }

    @State private var victoryBreakdown: SessionScoreBreakdown?
    @State private var isPaused = false

    /// #FF04C9 — кольцо минимализма и дуга прогресса на белом стоке.
    private let captureRingPink = Color(red: 255 / 255, green: 4 / 255, blue: 201 / 255)
    /// Неон: только дуга прогресса `#B600E4` (без белого базового кольца).
    private let captureRingNeonStroke = Color(red: 182 / 255, green: 0, blue: 228 / 255)
    private let captureRingNeonDiameter: CGFloat = 114
    private let pink = Color(red: 1, green: 4 / 255, blue: 201 / 255)
    private let yellow = Color(red: 1, green: 0.918, blue: 0)
    private let cursorImageSize = CGSize(width: 101, height: 152)
    /// Верх картинки в точке касания; сдвиг всего курсора влево.
    private let cursorLeftNudge: CGFloat = 22

    var body: some View {
        ZStack(alignment: .topLeading) {
            hudLeft
                .position(x: 21 + 104 / 2, y: 70 + 57 / 2)
            hudCenter
                .position(x: 130 + 126 / 2, y: 70 + 57 / 2)
            hudRight
                .position(x: 264 + 104 / 2, y: 70 + 57 / 2)

            if isSessionActive {
                sessionLayer
            } else {
                pyramidIconsStatic
                startButton
                    .position(x: FigmaScreen.width / 2, y: 614 + 77 / 2)
            }

            if case .playing = game.sessionPhase {
                pauseButton
                    .position(x: FigmaScreen.width - 37 - 20, y: 663 + 28)
            }

            if isPaused {
                pauseOverlay
            }

            if let b = victoryBreakdown {
                SessionResultsView(
                    breakdown: b,
                    onBank: {
                        game.applyBankRewardsAndStats(breakdown: b)
                        victoryBreakdown = nil
                        game.abortToIdle()
                        onBankToLab?()
                    },
                    onAgain: {
                        let n = max(5, min(10, iconsTotalSetting == 0 ? 10 : iconsTotalSetting))
                        game.startNewSession(iconsTotal: n)
                        victoryBreakdown = nil
                    }
                )
            }
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
        .contentShape(Rectangle())
        .gesture(sessionDragGesture)
        .onReceive(Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()) { date in
            if case .playing = game.sessionPhase, !isPaused {
                game.tick(now: date)
            }
            syncAmbientWithArenaState()
        }
        .onChange(of: game.sessionPhase) { newPhase in
            if case let .victory(b) = newPhase {
                victoryBreakdown = b
            }
            switch newPhase {
            case .idle, .victory:
                game.setFingerOnScreen(false)
            default:
                break
            }
            syncAmbientWithArenaState()
        }
        .onChange(of: isPaused) { paused in
            if paused { game.setFingerOnScreen(false) }
            syncAmbientWithArenaState()
        }
        .onAppear {
            syncAmbientWithArenaState()
        }
        .onDisappear {
            GameFeedback.shared.stopAmbientLoop()
        }
    }

    private func syncAmbientWithArenaState() {
        let runAmbient = {
            if case .playing = game.sessionPhase, !isPaused { return true }
            return false
        }()
        GameFeedback.shared.syncAmbientLoop(shouldPlay: runAmbient)
        if runAmbient {
            GameFeedback.shared.refreshAmbientVolumeFromSettings()
        }
    }

    private var isSessionActive: Bool {
        switch game.sessionPhase {
        case .idle: return false
        default: return true
        }
    }

    private var passiveCount: Int {
        game.chips.filter {
            if case .passiveFrozen = $0.phase { return true }
            return false
        }.count
    }

    private var hudRemainingDisplay: Int {
        switch game.sessionPhase {
        case .idle: return iconsRemainingLobby
        default: return max(0, game.chips.count - passiveCount)
        }
    }

    private var hudTotalDisplay: Int {
        switch game.sessionPhase {
        case .idle: return max(1, iconsTotalSetting)
        default: return max(1, game.chips.count)
        }
    }

    private var hudPointsDisplay: Int {
        switch game.sessionPhase {
        case .idle: return sessionPointsLobby
        default: return passiveCount
        }
    }

    private var hudEntropyDisplay: Int {
        switch game.sessionPhase {
        case .idle: return entropyLobby
        default: return game.entropySegments
        }
    }

    private var sessionDragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard case .playing = game.sessionPhase, !isPaused else { return }
                game.setFingerOnScreen(true)
                game.ringPosition = value.location
            }
            .onEnded { _ in
                game.setFingerOnScreen(false)
            }
    }

    // MARK: - Session layer

    private var sessionLayer: some View {
        ZStack {
            if case .victory = game.sessionPhase {
                Color.white.opacity(0.08)
                    .allowsHitTesting(false)
            }

            ForEach(game.chips) { chip in
                chipView(chip)
                    .position(chip.position)
                    .zIndex(chipZIndex(chip))
            }

            focusRingLayer
                .zIndex(1000)
        }
    }

    private func chipView(_ chip: ArenaChip) -> some View {
        let passive: Bool = {
            if case .passiveFrozen = chip.phase { return true }
            return false
        }()

        let warning: Bool = {
            if case .thawWarning = chip.phase { return true }
            return false
        }()

        let captureSec: CGFloat? = {
            if case let .capturing(s) = chip.phase { return CGFloat(s) }
            return nil
        }()

        let r = game.ringRadius
        let isCapturing = captureSec != nil
        let captureTrackDiameter: CGFloat = {
            switch effectiveActiveVisualTheme {
            case .neon: return captureRingNeonDiameter
            case .standard, .minimalism, .monochrome: return r * 2
            }
        }()
        let chipFrame: CGFloat = isCapturing ? max(captureTrackDiameter + 24, 101) : 72

        return ZStack {
            if let s = captureSec, game.capturePressLockChipId == chip.id,
               effectiveActiveVisualTheme == .standard {
                let hold = CGFloat(ArenaLayout.captureHoldSeconds)
                let progress = min(1, s / hold)
                Circle()
                    .stroke(Color.white, lineWidth: 6)
                    .opacity(Double(1 - progress))
                    .frame(width: captureTrackDiameter, height: captureTrackDiameter)
            }

            Group {
                if warning {
                    TimelineView(.animation(minimumInterval: 1.0 / 8.0, paused: false)) { ctx in
                        let pulse = ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1) < 0.5
                        Image(chip.kind.resolvedIconAssetName(activeVisualTheme: effectiveActiveVisualTheme, passiveFrozen: false))
                            .resizable()
                            .scaledToFit()
                            .frame(width: 60, height: 59)
                            .grayscale(0.35)
                            .opacity(pulse ? 1 : 0.35)
                    }
                } else {
                    Image(chip.kind.resolvedIconAssetName(activeVisualTheme: effectiveActiveVisualTheme, passiveFrozen: passive))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 59)
                }
            }

            if let s = captureSec, game.capturePressLockChipId == chip.id {
                let hold = CGFloat(ArenaLayout.captureHoldSeconds)
                let progress = min(1, s / hold)
                let secsLeft = max(0, Int(ceil(Double(hold) - Double(s))))
                let labelText = "\(secsLeft) sec"

                if effectiveActiveVisualTheme != .standard {
                    let progressStroke: Color = {
                        if effectiveActiveVisualTheme == .neon {
                            return captureRingNeonStroke
                        }
                        if effectiveActiveVisualTheme == .monochrome {
                            return Color.black
                        }
                        return Color.white
                    }()
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            progressStroke,
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: captureTrackDiameter, height: captureTrackDiameter)
                }

                Text(verbatim: labelText)
                    .font(.audex(15))
                    .foregroundStyle(pink)
                    /// Соседний слой с кольцом, не `VStack` — кольцо строго по центру иконки.
                    .offset(y: captureTrackDiameter / 2 + 6 + 8)
            }
        }
        .frame(width: chipFrame, height: chipFrame)
    }

    private func chipZIndex(_ chip: ArenaChip) -> Double {
        if game.isFingerOnScreen, game.capturePressLockChipId == chip.id {
            return 100
        }
        return 0
    }

    /// Курсор: `image 15` только при касании; верх картинки в точке касания, сдвиг влево.
    private var focusRingLayer: some View {
        Group {
            if game.isFingerOnScreen, case .playing = game.sessionPhase, !isPaused {
                Image("image 15")
                    .resizable()
                    .scaledToFit()
                    .frame(width: cursorImageSize.width, height: cursorImageSize.height)
                    .scaleEffect(x: -1, y: 1, anchor: .center)
                    .position(
                        x: game.ringPosition.x - cursorLeftNudge,
                        y: game.ringPosition.y + cursorImageSize.height / 2 - 8
                    )
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - HUD

    private var hudLeft: some View {
        ZStack {
            hudGroup6Background(width: 104)
            VStack(alignment: .center, spacing: 1) {
                Text(verbatim: "\(hudRemainingDisplay)/\(hudTotalDisplay)")
                    .font(.audex(15))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(verbatim: "LEFT")
                    .font(.audex(20))
                    .foregroundStyle(yellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 4)
            .frame(width: 104, height: 57)
        }
        .frame(width: 104, height: 57)
        .clipped()
    }

    private var hudCenter: some View {
        ZStack {
            hudGroup7Background(width: 126)
            VStack(alignment: .center, spacing: 2) {
                Text("POINTS:")
                    .font(.audex(15))
                    .foregroundStyle(Color.white)
                Text("\(hudPointsDisplay)")
                    .font(.audex(20))
                    .foregroundStyle(yellow)
            }
            .offset(y: 2)
        }
        .frame(width: 126, height: 57)
    }

    private var hudRight: some View {
        ZStack {
            hudGroup6Background(width: 104)
            VStack(alignment: .center, spacing: 4) {
                Text("ENTROPY")
                    .font(.audex(15))
                    .foregroundStyle(Color.white)
                entropyBar(filled: hudEntropyDisplay)
            }
            .offset(y: 0)
        }
        .frame(width: 104, height: 57)
    }

    private func hudGroup6Background(width: CGFloat) -> some View {
        Image("Group 6")
            .resizable()
            .scaledToFill()
            .frame(width: width, height: 57)
            .clipped()
    }

    private func hudGroup7Background(width: CGFloat) -> some View {
        Image("Group 7")
            .resizable()
            .scaledToFill()
            .frame(width: width, height: 57)
            .clipped()
    }

    /// Палитра entropy по макету: 0…3 белый, 4…7 жёлтый `#FFF704`, 8…10 розовый `#FF04C9` (все сегменты сплошные).
    private func entropyBar(filled: Int) -> some View {
        let f = min(10, max(0, filled))
        let border: Color
        let accent: Color
        let pinkMode: Bool
        if f >= 8 {
            border = Color(red: 1, green: 4 / 255, blue: 201 / 255)
            accent = border
            pinkMode = true
        } else if f >= 4 {
            border = Color(red: 1, green: 247 / 255, blue: 4 / 255)
            accent = border
            pinkMode = false
        } else {
            border = Color.white
            accent = Color.white
            pinkMode = false
        }

        return HStack(spacing: 1) {
            ForEach(0..<10, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(segmentFill(index: index, filled: f, accent: accent, pinkMode: pinkMode))
                    .frame(width: 6, height: 11)
            }
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 2)
        .frame(width: 74, height: 15)
        .background(Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255))
        .overlay(
            RoundedRectangle(cornerRadius: 45, style: .continuous)
                .stroke(border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 45, style: .continuous))
    }

    private func segmentFill(index: Int, filled: Int, accent: Color, pinkMode: Bool) -> Color {
        if pinkMode {
            return accent
        }
        return accent.opacity(index < filled ? 1 : 0.2)
    }

    // MARK: - Plinko (лобби)

    private var pyramidIconsStatic: some View {
        Group {
            ForEach(Array(LobbyPyramid.slots.enumerated()), id: \.offset) { _, slot in
                let name = slot.kind.resolvedIconAssetName(activeVisualTheme: effectiveActiveVisualTheme, passiveFrozen: false)
                socialIcon(name, centerX: slot.centerX, top: slot.top)
            }
        }
    }

    /// Порядок и позиции декоративных иконок в лобби (совпадают с `SocialIconKind` / макетом пирамиды).
    private enum LobbyPyramid {
        static let slots: [(kind: SocialIconKind, centerX: CGFloat, top: CGFloat)] = [
            (.youtube, 0, 184),
            (.vk, -45, 290),
            (.instagram, 45, 290),
            (.telegram, -90, 397),
            (.twitter, 0, 397),
            (.tiktok, 90, 397),
            (.facebook, -135, 504),
            (.whatsApp, -45, 504),
            (.discord, 45, 504),
            (.reddit, 135, 504)
        ]
    }

    private func socialIcon(_ name: String, centerX: CGFloat, top: CGFloat) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: 60, height: 59)
            .position(x: FigmaScreen.width / 2 + centerX, y: top + 59 / 2)
    }

    // MARK: - START

    private var startButton: some View {
        Button {
            GameFeedback.shared.playButtonTap()
            let n = max(5, min(10, iconsTotalSetting == 0 ? 10 : iconsTotalSetting))
            game.startNewSession(iconsTotal: n)
            game.ringPosition = CGPoint(x: FigmaScreen.width / 2, y: 560)
            isPaused = false
        } label: {
            ZStack {
                Image("image 18")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 240, height: 77)

                Text("START")
                    .font(.audex(35))
                    .tracking(-0.408)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.984, green: 0.718, blue: 0.02),
                                Color(red: 1, green: 0.882, blue: 0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            .frame(width: 240, height: 77)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Pause

    private var pauseButton: some View {
        Button {
            GameFeedback.shared.playButtonTap()
            game.setFingerOnScreen(false)
            isPaused = true
            game.pause()
        } label: {
            Image(systemName: "pause.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(pink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.55)
                .onTapGesture { }

            VStack(spacing: 16) {
                Text(verbatim: "PAUSED")
                    .font(.audex(22))
                    .foregroundStyle(yellow)

                Button {
                    GameFeedback.shared.playButtonTap()
                    isPaused = false
                    game.resume()
                } label: {
                    Text(verbatim: "RESUME")
                        .font(.audex(18))
                        .foregroundStyle(pink)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button {
                    GameFeedback.shared.playButtonTap()
                    isPaused = false
                    game.abortToIdle()
                } label: {
                    Text(verbatim: "EXIT")
                        .font(.audex(15))
                        .foregroundStyle(Color.white.opacity(0.75))
                }
                .buttonStyle(.plain)
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255).opacity(0.92))
            )
        }
    }
}

#Preview("Арена") {
    ScaledFigmaScreen {
        ZStack {
            Image("Frame 94043")
                .resizable()
                .scaledToFill()
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)
                .clipped()
            ArenaScreenView()
        }
    }
}
