import Foundation

/// Централизованные чтение/запись `UserDefaults` для логики вне `@AppStorage`.
enum PlayerProgressStore {
    private static var ud: UserDefaults { .standard }

    // MARK: - Upgrades

    static var focusRadiusLevel: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.upgradeFocusRadius)) }
        set { ud.set(newValue, forKey: AppStorageKeys.upgradeFocusRadius) }
    }

    static var stabilizerLevel: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.upgradeStabilizer)) }
        set { ud.set(newValue, forKey: AppStorageKeys.upgradeStabilizer) }
    }

    static var decelerationLevel: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.upgradeDeceleration)) }
        set { ud.set(newValue, forKey: AppStorageKeys.upgradeDeceleration) }
    }

    static let focusRadiusPrices = [100, 150, 225, 330, 500]
    static let stabilizerPrices = [80, 120, 180]
    static let decelerationPrices = [150, 225]

    static func nextFocusRadiusPrice() -> Int? {
        let l = focusRadiusLevel
        guard l < 5 else { return nil }
        return focusRadiusPrices[l]
    }

    static func nextStabilizerPrice() -> Int? {
        let l = stabilizerLevel
        guard l < 3 else { return nil }
        return stabilizerPrices[l]
    }

    static func nextDecelerationPrice() -> Int? {
        let l = decelerationLevel
        guard l < 2 else { return nil }
        return decelerationPrices[l]
    }

    // MARK: - Themes

    static var themeNeonOwned: Bool {
        get { ud.bool(forKey: AppStorageKeys.themeNeonOwned) }
        set { ud.set(newValue, forKey: AppStorageKeys.themeNeonOwned) }
    }

    static var themeMonoOwned: Bool {
        get { ud.bool(forKey: AppStorageKeys.themeMonoOwned) }
        set { ud.set(newValue, forKey: AppStorageKeys.themeMonoOwned) }
    }

    static var themeMinimalOwned: Bool {
        get { ud.bool(forKey: AppStorageKeys.themeMinimalOwned) }
        set { ud.set(newValue, forKey: AppStorageKeys.themeMinimalOwned) }
    }

    // MARK: - Bank / stats

    static var bankPoints: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.bankPoints)) }
        set { ud.set(newValue, forKey: AppStorageKeys.bankPoints) }
    }

    static var statTotalSessions: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.statTotalSessions)) }
        set { ud.set(newValue, forKey: AppStorageKeys.statTotalSessions) }
    }

    static var statRecordNoDefrost: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.statRecordNoDefrost)) }
        set { ud.set(newValue, forKey: AppStorageKeys.statRecordNoDefrost) }
    }

    static var statTotalPointsEarned: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.statTotalPointsEarned)) }
        set { ud.set(newValue, forKey: AppStorageKeys.statTotalPointsEarned) }
    }

    static var statMasterFocusProgress: Int {
        get { Int(ud.integer(forKey: AppStorageKeys.statMasterFocusProgress)) }
        set { ud.set(newValue, forKey: AppStorageKeys.statMasterFocusProgress) }
    }

    static func appendSessionScore(_ score: Int) {
        var arr = loadSessionScores()
        arr.append(score)
        if arr.count > 40 { arr.removeFirst(arr.count - 40) }
        if let data = try? JSONEncoder().encode(arr) {
            ud.set(data, forKey: AppStorageKeys.statSessionScoresJSON)
        }
    }

    static func loadSessionScores() -> [Int] {
        guard let data = ud.data(forKey: AppStorageKeys.statSessionScoresJSON),
              let arr = try? JSONDecoder().decode([Int].self, from: data)
        else { return [] }
        return arr
    }

    // MARK: - Achievements (+50 в банк при первом получении)

    private static func grantAchievementRewardIfNeeded(key: String, condition: Bool) {
        guard condition else { return }
        if ud.bool(forKey: key) { return }
        ud.set(true, forKey: key)
        bankPoints += 50
    }

    static func evaluateAchievementsAfterSession(
        sessionsCompleted: Int,
        hadAnyDefrost: Bool,
        masterFocusStreakEnd: Int,
        iconsInSession: Int
    ) {
        grantAchievementRewardIfNeeded(key: AppStorageKeys.achFirstSilence, condition: sessionsCompleted == 1)
        grantAchievementRewardIfNeeded(key: AppStorageKeys.achNoMisses, condition: !hadAnyDefrost && iconsInSession > 0)
        grantAchievementRewardIfNeeded(key: AppStorageKeys.achMasterFocus, condition: masterFocusStreakEnd >= 10)
        grantAchievementRewardIfNeeded(key: AppStorageKeys.achSaver500, condition: bankPoints >= 500)
        grantAchievementRewardIfNeeded(key: AppStorageKeys.achNoise10, condition: sessionsCompleted >= 10)

        let m = max(statMasterFocusProgress, min(10, masterFocusStreakEnd))
        statMasterFocusProgress = m
    }

    static func achievementUnlocked(_ key: String) -> Bool {
        ud.bool(forKey: key)
    }

    // MARK: - Reset

    static func resetAllProgress() {
        let keys = [
            AppStorageKeys.sessionPoints,
            AppStorageKeys.iconsRemaining,
            AppStorageKeys.iconsTotal,
            AppStorageKeys.entropySegments,
            AppStorageKeys.bankPoints,
            AppStorageKeys.statTotalSessions,
            AppStorageKeys.statRecordNoDefrost,
            AppStorageKeys.statTotalPointsEarned,
            AppStorageKeys.statSessionScoresJSON,
            AppStorageKeys.statMasterFocusProgress,
            AppStorageKeys.upgradeFocusRadius,
            AppStorageKeys.upgradeStabilizer,
            AppStorageKeys.upgradeDeceleration,
            AppStorageKeys.themeNeonOwned,
            AppStorageKeys.themeMonoOwned,
            AppStorageKeys.themeMinimalOwned,
            AppStorageKeys.activeVisualTheme,
            AppStorageKeys.achFirstSilence,
            AppStorageKeys.achNoMisses,
            AppStorageKeys.achMasterFocus,
            AppStorageKeys.achSaver500,
            AppStorageKeys.achNoise10
        ]
        keys.forEach { ud.removeObject(forKey: $0) }
        ud.set(10, forKey: AppStorageKeys.iconsTotal)
        ud.set(10, forKey: AppStorageKeys.iconsRemaining)
        ud.set(true, forKey: AppStorageKeys.themeMinimalOwned)
        ud.set(ActiveVisualTheme.minimalism.rawValue, forKey: AppStorageKeys.activeVisualTheme)
    }
}
