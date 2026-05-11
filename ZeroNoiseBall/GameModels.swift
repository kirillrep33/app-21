import CoreGraphics
import Foundation

// MARK: - Визуальная тема иконок (лаборатория → арена)

enum ActiveVisualTheme: String, CaseIterable, Codable {
    /// Сток: ассеты `a-1` … `a-10`.
    case standard
    /// Неон: `b-1` … `b-10` (при покупке темы).
    case neon
    /// Монохром: `c-1` … `c-10`.
    case monochrome
    /// Минимализм: те же слоты, что и сток (`a-1` … `a-10`).
    case minimalism

    init(stored: String) {
        self = Self(rawValue: stored) ?? .standard
    }
}

// MARK: - Icon definitions (ТЗ: таблица — источник правды)

enum SocialBehaviorKind: Int, Codable {
    case inertia = 0
    case shake = 1
    case jerk = 2
}

enum SocialIconKind: Int, CaseIterable, Codable, Identifiable {
    case youtube = 0
    case vk = 1
    case instagram = 2
    case telegram = 3
    case twitter = 4
    case tiktok = 5
    case facebook = 6
    case whatsApp = 7
    case discord = 8
    case reddit = 9

    var id: Int { rawValue }

    /// Слот 1…10 в порядке `SocialIconKind` (YouTube = 1, …, Reddit = 10).
    private var iconDeckIndex: Int { rawValue + 1 }

    /// Сток / минимализм: `a-1` … `a-10`.
    var stockIconAssetName: String { "a-\(iconDeckIndex)" }
    /// Неон: `b-1` … `b-10`.
    var neonIconAssetName: String { "b-\(iconDeckIndex)" }
    /// Монохром: `c-1` … `c-10`.
    var monochromeIconAssetName: String { "c-\(iconDeckIndex)" }
    /// Заморозка (`.passiveFrozen`): `off-1` … `off-10`.
    var frozenIconAssetName: String { "off-\(iconDeckIndex)" }

    /// Иконка для отрисовки: `off-*` при заморозке; иначе набор по `activeVisualTheme`.
    func resolvedIconAssetName(activeVisualTheme: ActiveVisualTheme, passiveFrozen: Bool) -> String {
        if passiveFrozen {
            return frozenIconAssetName
        }
        switch activeVisualTheme {
        case .neon:
            return neonIconAssetName
        case .monochrome:
            return monochromeIconAssetName
        case .standard, .minimalism:
            return stockIconAssetName
        }
    }

    /// Базовая скорость, px/s (Figma-пространство).
    var baseSpeed: CGFloat {
        switch self {
        case .youtube: return 250
        case .vk: return 300
        case .instagram: return 350
        case .telegram: return 400
        case .twitter: return 500
        case .tiktok: return 320
        case .facebook: return 280
        case .whatsApp: return 310
        case .discord: return 380
        case .reddit: return 290
        }
    }

    /// Время до начала таяния после заморозки, сек.
    var thawDelaySeconds: TimeInterval {
        switch self {
        case .youtube: return 20
        case .vk: return 18
        case .instagram: return 15
        case .telegram: return 12
        case .twitter: return 10
        case .tiktok: return 16
        case .facebook: return 19
        case .whatsApp: return 17
        case .discord: return 13
        case .reddit: return 18
        }
    }

    var behavior: SocialBehaviorKind {
        switch self {
        case .youtube, .facebook, .reddit: return .inertia
        case .vk, .instagram, .tiktok, .whatsApp: return .shake
        case .telegram, .twitter, .discord: return .jerk
        }
    }

    /// Множитель скорости при удержании кольцом: общий случай 50%; YouTube — 30% (замедление на 70%).
    var captureSpeedMultiplier: CGFloat {
        switch self {
        case .youtube: return 0.3
        default: return 0.5
        }
    }
}

// MARK: - Пирамида (стартовые центры в координатах Figma 390×844)

enum ArenaLayout {
    static let iconWidth: CGFloat = 60
    static let iconHeight: CGFloat = 59

    /// Центры 10 ячеек (как в макете `ArenaScreenView`).
    static let pyramidCenters: [CGPoint] = {
        let cx = FigmaScreen.width / 2
        func pt(_ dx: CGFloat, top: CGFloat) -> CGPoint {
            CGPoint(x: cx + dx, y: top + iconHeight / 2)
        }
        return [
            pt(0, top: 184),
            pt(-45, top: 290),
            pt(45, top: 290),
            pt(-90, top: 397),
            pt(0, top: 397),
            pt(90, top: 397),
            pt(-135, top: 504),
            pt(-45, top: 504),
            pt(45, top: 504),
            pt(135, top: 504)
        ]
    }()

    /// Поле отскоков: под HUD, над зоной кольца и таббаром.
    static let playBounds: CGRect = {
        CGRect(x: 12, y: 125, width: FigmaScreen.width - 24, height: 520)
    }()

    static let captureHoldSeconds: TimeInterval = 10
    static let thawBlinkSeconds: TimeInterval = 5

    static let focusRingBaseRadius: CGFloat = 38.5
}

// MARK: - Итог сессии

struct SessionScoreBreakdown: Equatable {
    var basePoints: Int
    var hadCleanSession: Bool
    var defrostCount: Int
    var finalPoints: Int

    /// База × 1.5 при отсутствии разморозок × 0.9^число разморозок, целое вниз.
    static func compute(frozenCount: Int, defrostCount: Int) -> SessionScoreBreakdown {
        let base = max(0, frozenCount)
        let clean = defrostCount == 0
        let multClean = clean ? 1.5 : 1.0
        let penalty = pow(0.9, Double(defrostCount))
        let raw = Double(base) * multClean * penalty
        let final = max(0, Int(floor(raw + 1e-9)))
        return SessionScoreBreakdown(
            basePoints: base,
            hadCleanSession: clean,
            defrostCount: defrostCount,
            finalPoints: final
        )
    }
}
