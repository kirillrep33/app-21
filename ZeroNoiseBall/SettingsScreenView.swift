import SwiftUI

/// Экран «Настройки» (макет 390×844 по Figma/CSS). Фон вкладки — в `RootShellView`.
struct SettingsScreenView: View {
    @AppStorage(AppStorageKeys.settingsBgNoise) private var bgNoiseLevel = 101.0 / 300.0
    @AppStorage(AppStorageKeys.settingsFxVolume) private var fxVolumeLevel = 101.0 / 300.0
    @AppStorage(AppStorageKeys.settingsVibSeizure) private var vibSeizure = true
    @AppStorage(AppStorageKeys.settingsVibBreakdown) private var vibBreakdown = true
    @AppStorage(AppStorageKeys.settingsVibMelting) private var vibMelting = false

    @AppStorage(AppStorageKeys.iconsTotal) private var iconsTotal = 10
    @AppStorage(AppStorageKeys.iconsRemaining) private var iconsRemaining = 10
    @AppStorage(AppStorageKeys.sessionPoints) private var sessionPoints = 0
    @AppStorage(AppStorageKeys.entropySegments) private var entropySegments = 0

    @AppStorage(AppStorageKeys.bankPoints) private var bankPoints = 0
    @AppStorage(AppStorageKeys.statTotalSessions) private var statTotalSessions = 0
    @AppStorage(AppStorageKeys.statRecordNoDefrost) private var statRecordNoDefrost = 0
    @AppStorage(AppStorageKeys.statTotalPointsEarned) private var statTotalPointsEarned = 0

    @State private var showDeleteConfirm = false

    private let yellowAccent = Color(red: 1, green: 0.918, blue: 0)
    private let pinkAccent = Color(red: 1, green: 4 / 255, blue: 201 / 255)
    private let blueBorder = Color(red: 0, green: 102 / 255, blue: 1)
    private let panelFill = Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255)
    private let greenAccent = Color(red: 0, green: 1, blue: 30 / 255)
    private let orangeAccent = Color(red: 1, green: 149 / 255, blue: 0)
    private let redDelete = Color(red: 245 / 255, green: 45 / 255, blue: 58 / 255)
    private let toggleGreen = Color(red: 52 / 255, green: 199 / 255, blue: 89 / 255)

    private let panelWidth: CGFloat = 344
    private let largePanelHeight: CGFloat = 182
    private let difficultyPanelHeight: CGFloat = 70

    private func toggleWithTapSound(_ source: Binding<Bool>) -> Binding<Bool> {
        Binding(
            get: { source.wrappedValue },
            set: { new in
                GameFeedback.shared.playButtonTap()
                source.wrappedValue = new
            }
        )
    }

    var body: some View {
        ZStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 70)

                    Text(verbatim: "SETTINGS")
                        .font(.audex(20))
                        .foregroundStyle(yellowAccent)
                        .frame(maxWidth: .infinity)

                    Color.clear.frame(height: 19)

                    soundsSection

                    Color.clear.frame(height: 20)

                    vibrationSection

                    Color.clear.frame(height: 18)

                    difficultySection

                    Color.clear.frame(height: 19)

                    deleteScoresButton

                    Color.clear.frame(height: 120)
                }
                .frame(width: FigmaScreen.width)
            }

            if showDeleteConfirm {
                deleteDataOverlay
            }
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
    }

    // MARK: - Delete confirmation (Frame 94047 / Rectangle 17 + Group 55 + Group 58/57)

    private var deleteDataOverlay: some View {
        ZStack {
            Color.black.opacity(0.8)
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)
                .onTapGesture {
                    GameFeedback.shared.playButtonTap()
                    showDeleteConfirm = false
                }

            VStack(spacing: 0) {
                Color.clear.frame(height: 295)

                deleteConfirmPanel

                Color.clear.frame(height: 23)

                HStack(spacing: 0) {
                    Spacer(minLength: 33)
                    HStack(spacing: 26) {
                        deleteConfirmButton(title: "NO") {
                            showDeleteConfirm = false
                        }
                        deleteConfirmButton(title: "YES") {
                            performDeleteAllScores()
                            showDeleteConfirm = false
                        }
                    }
                    Spacer(minLength: 33)
                }

                Spacer(minLength: 0)
            }
            .frame(width: FigmaScreen.width, height: FigmaScreen.height)
        }
    }

    private var deleteConfirmPanel: some View {
        HStack {
            Spacer(minLength: 0)
            ZStack {
                RoundedRectangle(cornerRadius: 39, style: .continuous)
                    .fill(panelFill)
                RoundedRectangle(cornerRadius: 39, style: .continuous)
                    .fill(Color.black.opacity(0.2))
                RoundedRectangle(cornerRadius: 39, style: .continuous)
                    .stroke(blueBorder, lineWidth: 2)

                VStack(spacing: 0) {
                    Color.clear.frame(height: 29)

                    Text(verbatim: "Are you sure you want to delete all your data?")
                        .font(.audex(20))
                        .foregroundStyle(yellowAccent)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .frame(width: 256)

                    Color.clear.frame(height: 8)

                    Text(verbatim: "Once you click \"Yes,\" all data will be deleted")
                        .font(.audex(15))
                        .foregroundStyle(pinkAccent.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .frame(width: 256)

                    Spacer(minLength: 0)
                }
            }
            .frame(width: panelWidth, height: largePanelHeight)
            Spacer(minLength: 0)
        }
    }

    private func deleteConfirmButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: {
            GameFeedback.shared.playButtonTap()
            action()
        }) {
            ZStack {
                Image("image 18")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 149, height: 48)
                Text(verbatim: title)
                    .font(.audex(20))
                    .foregroundStyle(yellowAccent)
            }
            .frame(width: 149, height: 48)
        }
        .buttonStyle(.plain)
    }

    // MARK: - SOUNDS

    private var soundsSection: some View {
        chromePanel(height: largePanelHeight, cornerRadius: 39) {
            VStack(spacing: 0) {
                Text(verbatim: "SOUNDS")
                    .font(.audex(15))
                    .foregroundStyle(pinkAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)

                Color.clear.frame(height: 19)

                HStack {
                    Text(verbatim: "Background noise level")
                        .font(.audex(15))
                        .foregroundStyle(Color.white)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)

                Color.clear.frame(height: 12)

                figmaSlider(value: $bgNoiseLevel)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 22)

                Color.clear.frame(height: 23)

                HStack {
                    Text(verbatim: "Effect volume")
                        .font(.audex(15))
                        .foregroundStyle(Color.white)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)

                Color.clear.frame(height: 12)

                figmaSlider(value: $fxVolumeLevel)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 22)

                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - VIBRATION

    private var vibrationSection: some View {
        chromePanel(height: largePanelHeight, cornerRadius: 39) {
            VStack(spacing: 0) {
                Text(verbatim: "VIBRATION")
                    .font(.audex(15))
                    .foregroundStyle(pinkAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)

                Color.clear.frame(height: 13)

                vibrationRow(title: "Seizure", isOn: toggleWithTapSound($vibSeizure))
                Color.clear.frame(height: 18)
                vibrationRow(title: "Breakdown", isOn: toggleWithTapSound($vibBreakdown))
                Color.clear.frame(height: 18)
                vibrationRow(title: "Melting", isOn: toggleWithTapSound($vibMelting))

                Spacer(minLength: 0)
            }
        }
    }

    private func vibrationRow(title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(verbatim: title)
                .font(.audex(15))
                .foregroundStyle(Color.white)
                .textCase(.none)
            Spacer(minLength: 0)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(toggleGreen)
                .scaleEffect(x: 0.95, y: 0.95, anchor: .center)
        }
        .padding(.horizontal, 22)
    }

    // MARK: - DIFFICULTY

    private var difficultySection: some View {
        chromePanel(height: difficultyPanelHeight, cornerRadius: 28) {
            VStack(spacing: 0) {
                Text(verbatim: "DIFFICULTY")
                    .font(.audex(15))
                    .foregroundStyle(pinkAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)

                Color.clear.frame(height: 11)

                HStack(spacing: 10) {
                    difficultyPill(count: 5, label: "5 icons", border: greenAccent, text: greenAccent, dimmed: iconsTotal != 5)
                    difficultyPill(count: 7, label: "7 icons", border: orangeAccent, text: orangeAccent, dimmed: iconsTotal != 7)
                    difficultyPill(count: 10, label: "10 icons", border: pinkAccent, text: pinkAccent, dimmed: iconsTotal != 10)
                }
                .padding(.horizontal, 12)

                Spacer(minLength: 0)
            }
        }
    }

    private func difficultyPill(count: Int, label: String, border: Color, text: Color, dimmed: Bool) -> some View {
        Button {
            GameFeedback.shared.playButtonTap()
            applyDifficulty(count)
        } label: {
            Text(verbatim: label)
                .font(.audex(15))
                .foregroundStyle(text)
                .frame(width: 100, height: 30)
                .background(panelFill)
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(border, lineWidth: 1)
                )
                .clipShape(Capsule(style: .continuous))
                .opacity(dimmed ? 0.2 : 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Delete

    private var deleteScoresButton: some View {
        Button {
            GameFeedback.shared.playButtonTap()
            showDeleteConfirm = true
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(panelFill.opacity(0.35))
                    .blur(radius: 6)
                    .frame(width: 316, height: 72)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(redDelete, lineWidth: 2)
                    .frame(width: 316, height: 72)
                    .shadow(color: redDelete.opacity(0.45), radius: 8, y: 0)
                Text(verbatim: "DELETE ALL SCORES")
                    .font(.audex(20))
                    .foregroundStyle(redDelete)
            }
            .frame(width: 316, height: 72)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Chrome

    private func chromePanel<Content: View>(height: CGFloat, cornerRadius: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Spacer(minLength: 0)
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(panelFill)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.black.opacity(0.2))
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(blueBorder, lineWidth: 2)
                content()
            }
            .frame(width: panelWidth, height: height)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Slider (Frame 10 / Ellipse 21)

    private func figmaSlider(value: Binding<Double>) -> some View {
        let trackW: CGFloat = 300
        let trackH: CGFloat = 10
        let knob: CGFloat = 16
        return ZStack(alignment: .leading) {
            Capsule()
                .fill(panelFill)
                .overlay(Capsule().stroke(blueBorder, lineWidth: 1))
                .frame(width: trackW, height: trackH)

            Capsule()
                .fill(yellowAccent)
                .frame(width: max(0, CGFloat(value.wrappedValue) * trackW), height: trackH)

            Circle()
                .fill(blueBorder)
                .overlay(Circle().stroke(yellowAccent, lineWidth: 1))
                .frame(width: knob, height: knob)
                .offset(x: CGFloat(value.wrappedValue) * (trackW - knob))
        }
        .frame(width: trackW, height: knob)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { gesture in
                    let x = min(max(0, gesture.location.x), trackW)
                    value.wrappedValue = Double(x / trackW)
                }
        )
    }

    // MARK: - Actions

    private func applyDifficulty(_ count: Int) {
        iconsTotal = count
        iconsRemaining = count
    }

    private func performDeleteAllScores() {
        PlayerProgressStore.resetAllProgress()
        bankPoints = 0
        statTotalSessions = 0
        statRecordNoDefrost = 0
        statTotalPointsEarned = 0
        sessionPoints = 0
        iconsTotal = 10
        iconsRemaining = 10
        entropySegments = 0
    }
}

#Preview("Настройки") {
    ScaledFigmaScreen {
        ZStack {
            FigmaSecondaryTabBackground()
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)
            SettingsScreenView()
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
    }
}
