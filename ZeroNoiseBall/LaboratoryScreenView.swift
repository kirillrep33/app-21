import SwiftUI

/// Экран «Лаборатория» (улучшения и темы), макет 390×844 по Figma. Фон экрана — в `RootShellView`.
struct LaboratoryScreenView: View {
    @AppStorage(AppStorageKeys.bankPoints) private var bankPoints = 0
    @AppStorage(AppStorageKeys.upgradeFocusRadius) private var focusRadiusUD = 0
    @AppStorage(AppStorageKeys.upgradeStabilizer) private var stabilizerUD = 0
    @AppStorage(AppStorageKeys.upgradeDeceleration) private var decelerationUD = 0
    @AppStorage(AppStorageKeys.themeNeonOwned) private var themeNeon = false
    @AppStorage(AppStorageKeys.themeMonoOwned) private var themeMono = false
    @AppStorage(AppStorageKeys.themeMinimalOwned) private var themeMinimal = true
    @AppStorage(AppStorageKeys.activeVisualTheme) private var activeVisualThemeRaw = ActiveVisualTheme.minimalism.rawValue

    private let pinkAccent = Color(red: 1, green: 4 / 255, blue: 201 / 255)
    private let yellowAccent = Color(red: 1, green: 0.918, blue: 0)
    private let dotFill = Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255)
    private let priceGradient = LinearGradient(
        colors: [
            Color(red: 0.984, green: 0.718, blue: 0.02),
            Color(red: 1, green: 0.882, blue: 0)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(height: 70)

            balancePill

            Color.clear.frame(height: 28)

            sectionHeader("List of improvements")
            Color.clear.frame(height: 8)

            improvementCard(
                height: 64,
                title: "Focus Radius",
                subtitle: "+5% per lvl",
                titleSize: 15,
                dotCount: 5,
                filledDots: min(5, focusRadiusUD),
                price: focusRadiusUD >= 5 ? "MAX" : "\(PlayerProgressStore.nextFocusRadiusPrice() ?? 0)",
                panelArt: "image 44",
                disabled: focusRadiusUD >= 5,
                onBuyTap: {
                    guard let price = PlayerProgressStore.nextFocusRadiusPrice() else { return }
                    beginPurchase(title: "Focus Radius", price: price) {
                        guard bankPoints >= price else { return }
                        bankPoints -= price
                        focusRadiusUD = min(5, focusRadiusUD + 1)
                    }
                }
            )

            Color.clear.frame(height: 16)

            improvementCard(
                height: 65,
                title: "Cooling stabilizer",
                subtitle: "+3 seconds per level",
                titleSize: 15,
                dotCount: 3,
                filledDots: min(3, stabilizerUD),
                price: stabilizerUD >= 3 ? "MAX" : "\(PlayerProgressStore.nextStabilizerPrice() ?? 0)",
                panelArt: "image 44-2",
                disabled: stabilizerUD >= 3,
                onBuyTap: {
                    guard let price = PlayerProgressStore.nextStabilizerPrice() else { return }
                    beginPurchase(title: "Cooling stabilizer", price: price) {
                        guard bankPoints >= price else { return }
                        bankPoints -= price
                        stabilizerUD = min(3, stabilizerUD + 1)
                    }
                }
            )

            Color.clear.frame(height: 16)

            improvementCard(
                height: 65,
                title: "Deceleration zone",
                subtitle: "−10% start speed per lvl",
                titleSize: 15,
                dotCount: 2,
                filledDots: min(2, decelerationUD),
                price: decelerationUD >= 2 ? "MAX" : "\(PlayerProgressStore.nextDecelerationPrice() ?? 0)",
                panelArt: "image 44-3",
                disabled: decelerationUD >= 2,
                onBuyTap: {
                    guard let price = PlayerProgressStore.nextDecelerationPrice() else { return }
                    beginPurchase(title: "Deceleration zone", price: price) {
                        guard bankPoints >= price else { return }
                        bankPoints -= price
                        decelerationUD = min(2, decelerationUD + 1)
                    }
                }
            )

            Color.clear.frame(height: 26)

            sectionHeader("Themes")
            Color.clear.frame(height: 10)

            themeCard(
                title: "NEON THEME",
                uppercase: false,
                price: "50",
                owned: themeNeon,
                leadingAsset: "image 30-3",
                panelArt: nil,
                theme: .neon,
                isSelected: ActiveVisualTheme(stored: activeVisualThemeRaw) == .neon,
                onBuyTap: {
                    beginPurchase(title: "Neon theme", price: 50) {
                        guard bankPoints >= 50, !themeNeon else { return }
                        bankPoints -= 50
                        themeNeon = true
                        activeVisualThemeRaw = ActiveVisualTheme.neon.rawValue
                    }
                }
            )
            Color.clear.frame(height: 16)
            themeCard(
                title: "Monochrome",
                uppercase: true,
                price: "50",
                owned: themeMono,
                leadingAsset: "image 30",
                panelArt: nil,
                theme: .monochrome,
                isSelected: ActiveVisualTheme(stored: activeVisualThemeRaw) == .monochrome,
                onBuyTap: {
                    beginPurchase(title: "Monochrome", price: 50) {
                        guard bankPoints >= 50, !themeMono else { return }
                        bankPoints -= 50
                        themeMono = true
                        activeVisualThemeRaw = ActiveVisualTheme.monochrome.rawValue
                    }
                }
            )
            Color.clear.frame(height: 16)
            themeCard(
                title: "Minimalism",
                uppercase: true,
                price: "50",
                owned: themeMinimal,
                leadingAsset: "image 30-2",
                panelArt: nil,
                theme: .minimalism,
                isSelected: ActiveVisualTheme(stored: activeVisualThemeRaw) == .minimalism,
                onBuyTap: {
                    beginPurchase(title: "Minimalism", price: 50) {
                        guard bankPoints >= 50, !themeMinimal else { return }
                        bankPoints -= 50
                        themeMinimal = true
                        activeVisualThemeRaw = ActiveVisualTheme.minimalism.rawValue
                    }
                }
            )

            Color.clear.frame(height: 76)
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height, alignment: .top)
        .onAppear { normalizeActiveThemeSelection() }
        .onChange(of: themeNeon) { _ in normalizeActiveThemeSelection() }
        .onChange(of: themeMono) { _ in normalizeActiveThemeSelection() }
        .onChange(of: themeMinimal) { _ in normalizeActiveThemeSelection() }
    }

    private func normalizeActiveThemeSelection() {
        let t = ActiveVisualTheme(stored: activeVisualThemeRaw)
        switch t {
        case .neon where !themeNeon:
            activeVisualThemeRaw = ActiveVisualTheme.standard.rawValue
        case .monochrome where !themeMono:
            activeVisualThemeRaw = ActiveVisualTheme.standard.rawValue
        case .minimalism where !themeMinimal:
            activeVisualThemeRaw = ActiveVisualTheme.standard.rawValue
        default:
            break
        }
    }

    private func beginPurchase(title: String, price: Int, action: @escaping () -> Void) {
        // Без всплывающего подтверждения: просто применяем покупку сразу.
        action()
    }

    // MARK: - Balance

    private var balancePill: some View {
        HStack {
            Spacer(minLength: 0)
            ZStack {
                HStack(spacing: 0) {
                    Image("image 25")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 119, height: 57)
                        .scaleEffect(x: -1, y: 1)
                        .clipped()
                    Image("image 25")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 119, height: 57)
                        .clipped()
                }
                .frame(width: 238, height: 57)
                .clipped()

                VStack(spacing: 2) {
                    Text(verbatim: "BALANCE")
                        .font(.audex(15))
                        .foregroundStyle(Color.white)
                    Text(verbatim: "\(bankPoints) POINTS")
                        .font(.audex(20))
                        .foregroundStyle(yellowAccent)
                }
            }
            .frame(width: 238, height: 57)
            Spacer(minLength: 0)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.audex(15))
            .foregroundStyle(yellowAccent)
            .padding(.horizontal, 14)
    }

    // MARK: - Improvement row

    private func improvementCard(
        height: CGFloat,
        title: String,
        subtitle: String,
        titleSize: CGFloat,
        dotCount: Int,
        filledDots: Int,
        price: String,
        panelArt: String,
        disabled: Bool = false,
        onBuyTap: @escaping () -> Void
    ) -> some View {
        HStack {
            Spacer(minLength: 0)
            ZStack(alignment: .leading) {
                Image("Group 563")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 362, height: height)
                    .clipped()

                HStack(alignment: .center, spacing: 8) {
                    Image(panelArt)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 76, height: max(36, height - 20))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: title)
                            .font(.audex(titleSize))
                            .foregroundStyle(Color.white)
                        Text(verbatim: subtitle)
                            .font(.audex(15))
                            .foregroundStyle(pinkAccent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(spacing: 6) {
                            ForEach(0..<dotCount, id: \.self) { index in
                                Circle()
                                    .stroke(pinkAccent, lineWidth: 1)
                                    .background(
                                        Circle()
                                            .fill(index < filledDots ? pinkAccent.opacity(0.45) : dotFill)
                                    )
                                    .frame(width: 17, height: 17)
                            }
                        }
                        if disabled {
                            Text(verbatim: "MAX")
                                .font(.audex(15))
                                .foregroundStyle(Color.white.opacity(0.55))
                        } else {
                            priceChip(text: price)
                        }
                    }
                }
                .padding(.leading, 10)
                .padding(.trailing, 10)
                .padding(.vertical, 10)
            }
            .frame(width: 362, height: height)
            .contentShape(Rectangle())
            .onTapGesture {
                guard !disabled else { return }
                GameFeedback.shared.playButtonTap()
                onBuyTap()
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Theme row

    private func themeCard(
        title: String,
        uppercase: Bool,
        price: String?,
        owned: Bool,
        leadingAsset: String?,
        panelArt: String?,
        theme: ActiveVisualTheme,
        isSelected: Bool,
        onBuyTap: @escaping () -> Void
    ) -> some View {
        HStack {
            Spacer(minLength: 0)
            ZStack(alignment: .leading) {
                Image("Group 563")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 362, height: 64)
                    .clipped()

                HStack(alignment: .center, spacing: 8) {
                    if let leadingAsset {
                        Image(leadingAsset)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 72, height: 52)
                    }

                    if let panelArt {
                        Image(panelArt)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 49, height: 50)
                            .clipShape(RoundedRectangle(cornerRadius: 80, style: .continuous))
                    }

                    Text(verbatim: uppercase ? title.uppercased() : title)
                        .font(.audex(20))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if owned {
                        ownedChip
                    } else if let price {
                        priceChip(text: price)
                    }
                }
                .padding(.leading, 10)
                .padding(.trailing, 10)
                .padding(.vertical, 7)
            }
            .frame(width: 362, height: 64)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? yellowAccent : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                if owned {
                    GameFeedback.shared.playButtonTap()
                    activeVisualThemeRaw = theme.rawValue
                } else if price != nil {
                    GameFeedback.shared.playButtonTap()
                    onBuyTap()
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func priceChip(text: String) -> some View {
        ZStack {
            Image("image 18")
                .resizable()
                .scaledToFit()
                .frame(width: 78, height: 25)
            Text(verbatim: text)
                .font(.audex(15))
                .tracking(-0.408)
                .foregroundStyle(priceGradient)
        }
    }

    private var ownedChip: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.white.opacity(0.22))
                .frame(width: 78, height: 25)
            Text(verbatim: "OWNED")
                .font(.audex(15))
                .tracking(-0.408)
                .foregroundStyle(Color.white)
        }
    }
}

#Preview("Лаборатория") {
    ScaledFigmaScreen {
        ZStack {
            FigmaSecondaryTabBackground()
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)
            LaboratoryScreenView()
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
    }
}
