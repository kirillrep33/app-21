import Combine
import CoreGraphics
import Foundation
import SwiftUI

// MARK: - Chip

enum ChipPhase: Equatable {
    case moving
    case capturing(seconds: TimeInterval)
    case passiveFrozen(secondsSinceFreeze: TimeInterval)
    case thawWarning(secondsInBlink: TimeInterval)
}

struct ArenaChip: Identifiable, Equatable {
    let id: UUID
    let kind: SocialIconKind
    var position: CGPoint
    var velocity: CGVector
    var phase: ChipPhase
    var shakeAccumulator: TimeInterval
    var jerkTimer: TimeInterval
    var nextJerkIn: TimeInterval
}

// MARK: - Controller

@MainActor
final class ArenaGameController: ObservableObject {
    enum SessionPhase: Equatable {
        case idle
        case playing
        case paused
        case victory(SessionScoreBreakdown)
    }

    @Published private(set) var chips: [ArenaChip] = []
    @Published private(set) var sessionPhase: SessionPhase = .idle
    @Published var ringPosition: CGPoint = CGPoint(x: FigmaScreen.width / 2, y: 560)
    @Published private(set) var entropySegments: Int = 0
    @Published private(set) var masterFocusStreak: Int = 0
    /// Палец на экране — прогресс захвата копится только при `true`.
    @Published private(set) var isFingerOnScreen = false
    /// Единственная «цель» касания (ближайшая к кольцу), пока палец не отпущен.
    @Published private(set) var capturePressLockChipId: UUID?

    private(set) var sessionDefrostCount: Int = 0
    private var peakMasterFocusStreak: Int = 0
    private var lastTick: Date?

    private let iconRadius: CGFloat = max(ArenaLayout.iconWidth, ArenaLayout.iconHeight) / 2

    var ringRadius: CGFloat {
        let lvl = PlayerProgressStore.focusRadiusLevel
        return ArenaLayout.focusRingBaseRadius * (1 + 0.05 * CGFloat(min(5, max(0, lvl))))
    }

    func startNewSession(iconsTotal: Int) {
        lastTick = nil
        sessionDefrostCount = 0
        masterFocusStreak = 0
        peakMasterFocusStreak = 0
        isFingerOnScreen = false
        capturePressLockChipId = nil
        sessionPhase = .playing

        let kindsPool = SocialIconKind.allCases.shuffled()
        let n = min(max(5, iconsTotal), 10)
        let picked = Array(kindsPool.prefix(n))
        let slotIndices = Array(0..<10).shuffled().prefix(n)

        chips = zip(picked, slotIndices).map { kind, slot in
            let center = ArenaLayout.pyramidCenters[Int(slot)]
            let dir = Self.randomUnitVector()
            let spd = Self.speedFor(kind: kind) * Self.decelerationMultiplier()
            return ArenaChip(
                id: UUID(),
                kind: kind,
                position: center,
                velocity: CGVector(dx: dir.dx * spd, dy: dir.dy * spd),
                phase: .moving,
                shakeAccumulator: 0,
                jerkTimer: 0,
                nextJerkIn: Self.randomJerkInterval()
            )
        }

        syncHUDCounts()
        GameFeedback.shared.playSessionStartHapticsOnly()
    }

    func pause() {
        if case .playing = sessionPhase {
            sessionPhase = .paused
            lastTick = nil
        }
    }

    func resume() {
        if case .paused = sessionPhase {
            sessionPhase = .playing
        }
    }

    func abortToIdle() {
        sessionPhase = .idle
        chips = []
        lastTick = nil
        isFingerOnScreen = false
        capturePressLockChipId = nil
        syncHUDCounts()
        GameFeedback.shared.stopAmbientLoop()
    }

    /// Синхронизация касания с `DragGesture` (арена).
    func setFingerOnScreen(_ down: Bool) {
        isFingerOnScreen = down
        if down {
            // Простое нажатие по мигающей иконке должно сразу вернуть её в "заморожено".
            let ring = ringPosition
            let rHit = ringRadius + iconRadius - 2
            if let targetId = pickPrimaryOverlapTargetId(ring: ring, rHit: rHit),
               let idx = chips.firstIndex(where: { $0.id == targetId }),
               case .thawWarning = chips[idx].phase {
                chips[idx].phase = .passiveFrozen(secondsSinceFreeze: 0)
                chips[idx].velocity = .zero
                masterFocusStreak += 1
                peakMasterFocusStreak = max(peakMasterFocusStreak, masterFocusStreak)
                syncHUDCounts()
                GameFeedback.shared.playReFreezeFromBlink()
            }
        } else {
            capturePressLockChipId = nil
            var c = chips
            for i in c.indices {
                if case let .capturing(s) = c[i].phase, s < ArenaLayout.captureHoldSeconds {
                    let kind = c[i].kind
                    let dir = Self.randomUnitVector()
                    let spd = Self.speedFor(kind: kind) * Self.decelerationMultiplier()
                    c[i].phase = .moving
                    c[i].velocity = CGVector(dx: dir.dx * spd, dy: dir.dy * spd)
                }
            }
            chips = c
        }
    }

    func tick(now: Date) {
        guard case .playing = sessionPhase else { return }
        let dt: TimeInterval
        if let last = lastTick {
            dt = min(1.0 / 30.0, max(0, now.timeIntervalSince(last)))
        } else {
            dt = 1.0 / 60.0
        }
        lastTick = now

        let ring = ringPosition
        let rHit = ringRadius + iconRadius - 2

        let anyCapturing = chips.contains {
            if case .capturing = $0.phase { return true }
            return false
        }
        // Пока нет активного `.capturing`, "цель" должна соответствовать текущему положению кольца.
        // Тогда клик по мигающей иконке реально превращает её в locked-цель и предотвращает разморозку.
        if isFingerOnScreen, !anyCapturing {
            capturePressLockChipId = pickPrimaryOverlapTargetId(ring: ring, rHit: rHit)
        }

        for i in chips.indices {
            updateChip(index: i, dt: dt, ring: ring, rHit: rHit)
        }

        resolveIconCollisions()
        updateEntropyHUD()

        if checkVictory() {
            let breakdown = SessionScoreBreakdown.compute(
                frozenCount: chips.count,
                defrostCount: sessionDefrostCount
            )
            GameFeedback.shared.playVictory()
            GameFeedback.shared.stopAmbientLoop()
            sessionPhase = .victory(breakdown)
            lastTick = nil
            isFingerOnScreen = false
            capturePressLockChipId = nil
            syncHUDCounts()
        }
    }

    func applyBankRewardsAndStats(breakdown: SessionScoreBreakdown) {
        let bank = PlayerProgressStore.bankPoints + breakdown.finalPoints
        PlayerProgressStore.bankPoints = bank
        PlayerProgressStore.statTotalPointsEarned += breakdown.finalPoints
        PlayerProgressStore.statTotalSessions += 1
        if breakdown.defrostCount == 0 {
            PlayerProgressStore.statRecordNoDefrost += 1
        }
        PlayerProgressStore.appendSessionScore(breakdown.finalPoints)
        PlayerProgressStore.evaluateAchievementsAfterSession(
            sessionsCompleted: PlayerProgressStore.statTotalSessions,
            hadAnyDefrost: breakdown.defrostCount > 0,
            masterFocusStreakEnd: peakMasterFocusStreak,
            iconsInSession: chips.count
        )
    }

    // MARK: - Private

    private func checkVictory() -> Bool {
        guard !chips.isEmpty else { return false }
        return chips.allSatisfy {
            switch $0.phase {
            case .passiveFrozen:
                return true
            case .thawWarning:
                // Для тестов: мигающая цель всё ещё считаем "замороженной" до полного размораживания.
                return true
            default:
                return false
            }
        }
    }

    private func syncHUDCounts() {
        let total = chips.isEmpty ? Int(UserDefaults.standard.integer(forKey: AppStorageKeys.iconsTotal)) : chips.count
        let secured = chips.filter {
            if case .passiveFrozen = $0.phase { return true }
            return false
        }.count
        let remaining = max(0, total - secured)
        UserDefaults.standard.set(total, forKey: AppStorageKeys.iconsTotal)
        UserDefaults.standard.set(remaining, forKey: AppStorageKeys.iconsRemaining)
        UserDefaults.standard.set(secured, forKey: AppStorageKeys.sessionPoints)
    }

    /// Ближайшая к кольцу цель в зоне захвата.
    /// Всегда отдаём приоритет мигающим (`.thawWarning`), чтобы клик по «тающей»
    /// иконке в первую очередь спасал именно её, даже если рядом есть
    /// чуть более близкая иконка в `.moving`.
    private func pickPrimaryOverlapTargetId(ring: CGPoint, rHit: CGFloat) -> UUID? {
        var bestThaw: (UUID, CGFloat)?
        var bestMoving: (UUID, CGFloat)?
        for c in chips {
            let d = hypot(c.position.x - ring.x, c.position.y - ring.y)
            guard d < rHit else { continue }
            switch c.phase {
            case .thawWarning:
                if bestThaw == nil || d < bestThaw!.1 {
                    bestThaw = (c.id, d)
                }
            case .moving:
                if bestMoving == nil || d < bestMoving!.1 {
                    bestMoving = (c.id, d)
                }
            default:
                break
            }
        }
        return bestThaw?.0 ?? bestMoving?.0
    }

    private func updateEntropyHUD() {
        let prevSeg = entropySegments
        var seg = 0
        for c in chips {
            if case let .passiveFrozen(t) = c.phase {
                let thaw = effectiveThawDelay(for: c.kind)
                if t > thaw * 0.72 { seg += 1 }
            }
            if case .thawWarning = c.phase { seg += 3 }
            if case let .capturing(s) = c.phase, s > ArenaLayout.captureHoldSeconds * 0.75 { seg += 1 }
        }
        let newSeg = min(10, seg)
        if newSeg > prevSeg, case .playing = sessionPhase {
            GameFeedback.shared.playEntropyStep()
        }
        entropySegments = newSeg
        UserDefaults.standard.set(entropySegments, forKey: AppStorageKeys.entropySegments)
    }

    private func updateChip(index i: Int, dt: TimeInterval, ring: CGPoint, rHit: CGFloat) {
        var chip = chips[i]
        let dist = hypot(chip.position.x - ring.x, chip.position.y - ring.y)
        let overlapping = dist < rHit
        let locked = capturePressLockChipId == chip.id

        switch chip.phase {
        case .moving:
            if overlapping, isFingerOnScreen, locked {
                chip.phase = .capturing(seconds: 0)
                chips[i] = chip
                GameFeedback.shared.playCaptureStarted()
                return
            }
            integrateMoving(chip: &chip, dt: dt)
            chips[i] = chip

        case .capturing(let sec):
            if !overlapping {
                chip.phase = .moving
                if capturePressLockChipId == chip.id { capturePressLockChipId = nil }
                let dir = Self.randomUnitVector()
                let spd = Self.speedFor(kind: chip.kind) * Self.decelerationMultiplier()
                chip.velocity = CGVector(dx: dir.dx * spd, dy: dir.dy * spd)
                chips[i] = chip
                masterFocusStreak = 0
                return
            }
            guard isFingerOnScreen else {
                applyCaptureMotion(chip: &chip, ring: ring, dt: dt)
                chips[i] = chip
                return
            }
            let next = sec + dt
            applyCaptureMotion(chip: &chip, ring: ring, dt: dt)
            if next >= ArenaLayout.captureHoldSeconds {
                chip.phase = .passiveFrozen(secondsSinceFreeze: 0)
                chip.velocity = .zero
                if capturePressLockChipId == chip.id { capturePressLockChipId = nil }
                masterFocusStreak += 1
                peakMasterFocusStreak = max(peakMasterFocusStreak, masterFocusStreak)
                syncHUDCounts()
                GameFeedback.shared.playCaptureSecured()
            } else {
                chip.phase = .capturing(seconds: next)
            }
            chips[i] = chip

        case .passiveFrozen(let t):
            let thaw = effectiveThawDelay(for: chip.kind)
            let nt = t + dt
            if nt >= thaw {
                chip.phase = .thawWarning(secondsInBlink: 0)
                GameFeedback.shared.playThawWarningBegan()
            } else {
                chip.phase = .passiveFrozen(secondsSinceFreeze: nt)
            }
            chips[i] = chip

        case .thawWarning(let b):
            // Если палец попал по мигающей цели — сразу возвращаем её в `.passiveFrozen`.
            if overlapping, isFingerOnScreen, locked {
                chip.phase = .passiveFrozen(secondsSinceFreeze: 0)
                chip.velocity = .zero
                chips[i] = chip
                masterFocusStreak += 1
                peakMasterFocusStreak = max(peakMasterFocusStreak, masterFocusStreak)
                syncHUDCounts()
                return
            }
            let nb = b + dt
            if nb >= ArenaLayout.thawBlinkSeconds {
                chip.phase = .moving
                let dir = Self.randomUnitVector()
                let spd = Self.speedFor(kind: chip.kind) * Self.decelerationMultiplier()
                chip.velocity = CGVector(dx: dir.dx * spd, dy: dir.dy * spd)
                sessionDefrostCount += 1
                masterFocusStreak = 0
                syncHUDCounts()
                GameFeedback.shared.playDefrostToMoving()
            } else {
                chip.phase = .thawWarning(secondsInBlink: nb)
            }
            chips[i] = chip
        }
    }

    private func effectiveThawDelay(for kind: SocialIconKind) -> TimeInterval {
        let bonus = TimeInterval(PlayerProgressStore.stabilizerLevel) * 3
        return kind.thawDelaySeconds + bonus
    }

    private func integrateMoving(chip: inout ArenaChip, dt: TimeInterval) {
        var v = chip.velocity
        var p = chip.position

        switch chip.kind.behavior {
        case .jerk:
            chip.jerkTimer += dt
            if chip.jerkTimer >= chip.nextJerkIn {
                chip.jerkTimer = 0
                chip.nextJerkIn = Self.randomJerkInterval()
                let imp = Self.randomUnitVector()
                let push: CGFloat = Self.speedFor(kind: chip.kind) * 0.85
                v.dx += imp.dx * push
                v.dy += imp.dy * push
            }
        case .shake:
            chip.shakeAccumulator += dt
            if chip.shakeAccumulator >= 0.2 {
                chip.shakeAccumulator = 0
                v.dx += CGFloat.random(in: -40 ... 40)
                v.dy += CGFloat.random(in: -40 ... 40)
            }
        case .inertia:
            break
        }

        let maxS = Self.speedFor(kind: chip.kind) * Self.decelerationMultiplier() * 1.35
        let s = hypot(v.dx, v.dy)
        if s > maxS && s > 0.001 {
            v.dx *= maxS / s
            v.dy *= maxS / s
        }

        p.x += v.dx * dt
        p.y += v.dy * dt

        let b = ArenaLayout.playBounds
        let r = iconRadius
        if p.x < b.minX + r {
            p.x = b.minX + r
            v.dx = abs(v.dx)
        }
        if p.x > b.maxX - r {
            p.x = b.maxX - r
            v.dx = -abs(v.dx)
        }
        if p.y < b.minY + r {
            p.y = b.minY + r
            v.dy = abs(v.dy)
        }
        if p.y > b.maxY - r {
            p.y = b.maxY - r
            v.dy = -abs(v.dy)
        }

        chip.position = p
        chip.velocity = v
    }

    private func applyCaptureMotion(chip: inout ArenaChip, ring: CGPoint, dt: TimeInterval) {
        var v = chip.velocity
        let capMul = chip.kind.captureSpeedMultiplier

        switch chip.kind.behavior {
        case .inertia:
            let ax = (ring.x - chip.position.x) * 2.2
            let ay = (ring.y - chip.position.y) * 2.2
            v.dx += ax * dt
            v.dy += ay * dt
        case .shake:
            chip.shakeAccumulator += dt
            if chip.shakeAccumulator >= 0.2 {
                chip.shakeAccumulator = 0
                v.dx += CGFloat.random(in: -55 ... 55)
                v.dy += CGFloat.random(in: -55 ... 55)
            }
        case .jerk:
            chip.jerkTimer += dt
            if chip.jerkTimer >= chip.nextJerkIn {
                chip.jerkTimer = 0
                chip.nextJerkIn = Self.randomJerkInterval()
                let imp = Self.randomUnitVector()
                let push = Self.speedFor(kind: chip.kind) * 0.45
                v.dx += imp.dx * push
                v.dy += imp.dy * push
            }
        }

        let baseCap = Self.speedFor(kind: chip.kind) * Self.decelerationMultiplier() * capMul
        let s = hypot(v.dx, v.dy)
        if s > baseCap && s > 0.001 {
            v.dx *= baseCap / s
            v.dy *= baseCap / s
        }

        var p = chip.position
        p.x += v.dx * dt
        p.y += v.dy * dt

        let b = ArenaLayout.playBounds.insetBy(dx: -8, dy: -8)
        let r = iconRadius
        if p.x < b.minX + r { p.x = b.minX + r; v.dx *= -0.4 }
        if p.x > b.maxX - r { p.x = b.maxX - r; v.dx *= -0.4 }
        if p.y < b.minY + r { p.y = b.minY + r; v.dy *= -0.4 }
        if p.y > b.maxY - r { p.y = b.maxY - r; v.dy *= -0.4 }

        chip.position = p
        chip.velocity = v
    }

    private func resolveIconCollisions() {
        let n = chips.count
        guard n > 1 else { return }
        let rest = iconRadius * 2
        for i in 0..<n {
            for j in (i + 1)..<n {
                var a = chips[i]
                var b = chips[j]
                guard case .moving = a.phase, case .moving = b.phase else { continue }

                let dx = b.position.x - a.position.x
                let dy = b.position.y - a.position.y
                let dist = hypot(dx, dy)
                if dist < 0.001 { continue }
                if dist < rest {
                    let nx = dx / dist
                    let ny = dy / dist
                    let overlap = rest - dist
                    a.position.x -= nx * overlap * 0.5
                    a.position.y -= ny * overlap * 0.5
                    b.position.x += nx * overlap * 0.5
                    b.position.y += ny * overlap * 0.5

                    let rvx = b.velocity.dx - a.velocity.dx
                    let rvy = b.velocity.dy - a.velocity.dy
                    let velAlong = rvx * nx + rvy * ny
                    if velAlong < 0 {
                        let e: CGFloat = 0.92
                        let j = -(1 + e) * velAlong / 2
                        let jx = j * nx
                        let jy = j * ny
                        a.velocity.dx -= jx
                        a.velocity.dy -= jy
                        b.velocity.dx += jx
                        b.velocity.dy += jy
                    }
                    chips[i] = a
                    chips[j] = b
                }
            }
        }
    }

    private static func speedFor(kind: SocialIconKind) -> CGFloat {
        kind.baseSpeed
    }

    private static func decelerationMultiplier() -> CGFloat {
        let lvl = PlayerProgressStore.decelerationLevel
        return max(0.35, 1 - 0.1 * CGFloat(min(2, max(0, lvl))))
    }

    private static func randomUnitVector() -> CGVector {
        let ang = CGFloat.random(in: 0 ..< (.pi * 2))
        return CGVector(dx: cos(ang), dy: sin(ang))
    }

    private static func randomJerkInterval() -> TimeInterval {
        .random(in: 2 ... 3)
    }
}
