import Foundation

enum AppStorageKeys {
    static let sessionPoints = "znb_sessionPoints"
    static let iconsRemaining = "znb_iconsRemaining"
    static let iconsTotal = "znb_iconsTotal"
    static let entropySegments = "znb_entropySegments"
    /// Баллы в банке (экран лаборатории).
    static let bankPoints = "znb_bankPoints"

    static let statTotalSessions = "znb_statTotalSessions"
    static let statRecordNoDefrost = "znb_statRecordNoDefrost"
    static let statTotalPointsEarned = "znb_statTotalPointsEarned"
    /// JSON-массив очков последних сессий (для графика).
    static let statSessionScoresJSON = "znb_statSessionScoresJSON"
    /// Прогресс «Мастер фокуса» 0…10 (последнее сохранённое значение).
    static let statMasterFocusProgress = "znb_statMasterFocusProgress"

    static let upgradeFocusRadius = "znb_upgradeFocusRadius"
    static let upgradeStabilizer = "znb_upgradeStabilizer"
    static let upgradeDeceleration = "znb_upgradeDeceleration"

    static let themeNeonOwned = "znb_themeNeonOwned"
    static let themeMonoOwned = "znb_themeMonoOwned"
    static let themeMinimalOwned = "znb_themeMinimalOwned"
    /// Выбранная визуальная тема иконок (`ActiveVisualTheme.rawValue`).
    static let activeVisualTheme = "znb_activeVisualTheme"

    static let achFirstSilence = "znb_ach_firstSilence"
    static let achNoMisses = "znb_ach_noMisses"
    static let achMasterFocus = "znb_ach_masterFocus"
    static let achSaver500 = "znb_ach_saver500"
    static let achNoise10 = "znb_ach_noise10"

    /// Уровень фонового шума 0…1 (экран настроек).
    static let settingsBgNoise = "znb_settingsBgNoise"
    /// Громкость эффектов 0…1.
    static let settingsFxVolume = "znb_settingsFxVolume"
    static let settingsVibSeizure = "znb_settingsVibSeizure"
    static let settingsVibBreakdown = "znb_settingsVibBreakdown"
    static let settingsVibMelting = "znb_settingsVibMelting"
}
