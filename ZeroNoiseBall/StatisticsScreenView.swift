import SwiftUI

/// Экран «Статистика» (макет по Figma). Фон вкладки — в `RootShellView`.
struct StatisticsScreenView: View {
    @AppStorage(AppStorageKeys.statTotalSessions) private var totalSessions = 0
    @AppStorage(AppStorageKeys.statRecordNoDefrost) private var recordNoDefrost = 0
    @AppStorage(AppStorageKeys.statTotalPointsEarned) private var totalPointsEarned = 0
    @AppStorage(AppStorageKeys.statMasterFocusProgress) private var masterFocusProgress = 0
    @AppStorage(AppStorageKeys.bankPoints) private var bankPoints = 0

    @AppStorage(AppStorageKeys.achFirstSilence) private var achFirstSilence = false
    @AppStorage(AppStorageKeys.achNoMisses) private var achNoMisses = false
    @AppStorage(AppStorageKeys.achMasterFocus) private var achMasterFocus = false
    @AppStorage(AppStorageKeys.achSaver500) private var achSaver500 = false
    @AppStorage(AppStorageKeys.achNoise10) private var achNoise10 = false

    @State private var sessionScores: [Int] = []

    private let yellowAccent = Color(red: 1, green: 0.918, blue: 0)
    private let pinkAccent = Color(red: 1, green: 4 / 255, blue: 201 / 255)
    private let blueAccent = Color(red: 0, green: 102 / 255, blue: 1)

    /// Высота блока графика.
    private let chartBlockHeight: CGFloat = 188

    private let achievementRowHeight: CGFloat = 66
    private let achievementRowSpacing: CGFloat = 5

    var body: some View {
        ZStack {
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 60)

                    Text(verbatim: "STATISTICS")
                        .font(.audex(20))
                        .foregroundStyle(yellowAccent)
                        .frame(maxWidth: .infinity)

                    Color.clear.frame(height: 18)

                    statCardsRow

                    Color.clear.frame(height: 18)

                    Text(verbatim: "POINTS OVER SESSIONS")
                        .font(.audex(15))
                        .foregroundStyle(yellowAccent)
                        .padding(.horizontal, 20)

                    Color.clear.frame(height: 6)

                    chartBlock(scores: sessionScores)
                        .padding(.horizontal, 20)

                    Color.clear.frame(height: 18)

                    Text(verbatim: "ACHIEVEMENTS")
                        .font(.audex(20))
                        .foregroundStyle(yellowAccent)
                        .padding(.horizontal, 20)

                    Color.clear.frame(height: 8)

                    achievementRow(
                        title: "First Silence",
                        subtitle: "Complete the first session",
                        trailing: achFirstSilence ? .checkmark : .noneLabel,
                        panelArt: "image 44"
                    )
                    Color.clear.frame(height: achievementRowSpacing)
                    achievementRow(
                        title: "No Misses",
                        subtitle: "Complete a session without any resets",
                        trailing: achNoMisses ? .checkmark : .noneLabel,
                        panelArt: "image 44-2"
                    )
                    Color.clear.frame(height: achievementRowSpacing)
                    achievementRow(
                        title: "Master of Focus",
                        subtitle: "Hold 10 icons in a row without any misses",
                        trailing: achMasterFocus ? .checkmark : .progress(current: masterFocusProgress, max: 10),
                        panelArt: "image 44-3"
                    )
                    Color.clear.frame(height: achievementRowSpacing)
                    achievementRow(
                        title: "Saver",
                        subtitle: "Accumulate 500 points in the bank",
                        trailing: achSaver500 ? .checkmark : .percent(min(100, (bankPoints * 100) / 500)),
                        panelArt: "image 44-5"
                    )
                    Color.clear.frame(height: achievementRowSpacing)
                    achievementRow(
                        title: "Noise Canceller",
                        subtitle: "Complete 10 sessions",
                        trailing: achNoise10 ? .checkmark : .progress(current: min(10, totalSessions), max: 10),
                        panelArt: "image 44-6"
                    )

                    Color.clear.frame(height: 100)
                }
                .frame(width: FigmaScreen.width)
            }
            .modifier(StatisticsScrollBounceModifier())
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
        .onAppear {
            sessionScores = PlayerProgressStore.loadSessionScores()
        }
        .onChange(of: totalSessions) { _ in
            sessionScores = PlayerProgressStore.loadSessionScores()
        }
    }

    // MARK: - Top stats

    private var statCardsRow: some View {
        HStack(spacing: 0) {
            statCard(
                icon: {
                    Image("calendar-svgrepo-com (2) 1")
                        .resizable()
                        .renderingMode(.template)
                        .foregroundStyle(pinkAccent)
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                },
                label: "Total sessions",
                value: "\(totalSessions)"
            )
            Spacer(minLength: 7)
            statCard(
                icon: {
                    Image("crystal-growth-svgrepo-com 1")
                        .resizable()
                        .renderingMode(.template)
                        .foregroundStyle(pinkAccent)
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                },
                label: "Record without defrosting",
                value: "\(recordNoDefrost)",
                narrow: true
            )
            Spacer(minLength: 7)
            statCard(
                icon: {
                    Image(systemName: "star.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(pinkAccent)
                },
                label: "Total points earned",
                value: "\(totalPointsEarned)"
            )
        }
        .frame(width: 350)
        .padding(.horizontal, 20)
    }

    private func statCard(
        @ViewBuilder icon: () -> some View,
        label: String,
        value: String,
        narrow: Bool = false
    ) -> some View {
        let width: CGFloat = narrow ? 95 : 112
        return ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(blueAccent.opacity(0.9), lineWidth: 1)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.black.opacity(0.25))
                )
            VStack(alignment: .center, spacing: 6) {
                icon()
                Text(verbatim: label)
                    .font(.audex(10))
                    .foregroundStyle(pinkAccent)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.75)
                Text(verbatim: value)
                    .font(.audex(25))
                    .foregroundStyle(yellowAccent)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
        }
        .frame(width: width, height: 70)
    }

    // MARK: - Chart

    private func chartBlock(scores: [Int]) -> some View {
        ZStack(alignment: .topLeading) {
            Image("image 44-4")
                .resizable()
                .scaledToFill()
                .frame(width: 350, height: chartBlockHeight)
                .clipped()

            SessionScoresLineChartOverlay(scores: scores)
                .frame(width: 350, height: chartBlockHeight)

            if scores.isEmpty {
                Text(verbatim: "NO DATA YET")
                    .font(.audex(12))
                    .foregroundStyle(Color.white.opacity(0.38))
                    .frame(width: 350, height: chartBlockHeight)
            }
        }
        .frame(width: 350, height: chartBlockHeight)
    }

    // MARK: - Achievements

    private enum AchievementTrailing {
        case checkmark
        case noneLabel
        case progress(current: Int, max: Int)
        case percent(Int)
    }

    private func achievementRow(title: String, subtitle: String, trailing: AchievementTrailing, panelArt: String) -> some View {
        HStack {
            Spacer(minLength: 0)
            ZStack(alignment: .leading) {
                achievementPillBackground

                HStack(alignment: .center, spacing: 6) {
                    Image(panelArt)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 48, height: 30)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: title)
                            .font(.audex(12))
                            .foregroundStyle(Color.white)
                            .lineLimit(2)
                            .minimumScaleFactor(0.72)
                        Text(verbatim: subtitle)
                            .font(.audex(10))
                            .foregroundStyle(pinkAccent)
                            .lineLimit(2)
                            .minimumScaleFactor(0.72)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

                    achievementTrailingView(trailing)
                        .frame(width: 40, alignment: .center)
                }
                .padding(.leading, 12)
                .padding(.trailing, 10)
                .padding(.vertical, 5)
            }
            .frame(width: 350, height: achievementRowHeight)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Spacer(minLength: 0)
        }
    }

    private var achievementPillBackground: some View {
        ZStack {
            Color.black.opacity(0.28)
            Image("Group 563")
                .resizable()
                .scaledToFit()
                .frame(width: 350, height: achievementRowHeight)
        }
    }

    @ViewBuilder
    private func achievementTrailingView(_ kind: AchievementTrailing) -> some View {
        switch kind {
        case .checkmark:
            Image("image 45")
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 31)
        case .noneLabel:
            Text(verbatim: "NONE")
                .font(.audex(9))
                .foregroundStyle(blueAccent)
                .frame(width: 40, height: 20)
                .background(
                    Capsule()
                        .stroke(blueAccent.opacity(0.6), lineWidth: 1)
                        .background(Capsule().fill(Color.black.opacity(0.35)))
                )
        case let .progress(current, max):
            ZStack {
                Circle()
                    .stroke(Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255), lineWidth: 2.5)
                    .frame(width: 32, height: 32)
                Circle()
                    .trim(from: 0, to: CGFloat(current) / CGFloat(max))
                    .stroke(yellowAccent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 32, height: 32)
                Text(verbatim: "\(current)/\(max)")
                    .font(.audex(7))
                    .foregroundStyle(yellowAccent)
            }
        case let .percent(p):
            ZStack {
                Circle()
                    .stroke(Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255), lineWidth: 2.5)
                    .frame(width: 32, height: 32)
                Circle()
                    .trim(from: 0, to: CGFloat(p) / 100)
                    .stroke(yellowAccent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 32, height: 32)
                Text(verbatim: "\(p)%")
                    .font(.audex(10))
                    .foregroundStyle(yellowAccent)
            }
        }
    }
}

// MARK: - Chart overlay (сетка + линия + подписи осей)

private struct SessionScoresLineChartOverlay: View {
    let scores: [Int]

    private let blueLine = Color(red: 0, green: 102 / 255, blue: 1)
    private let pinkLine = Color(red: 1, green: 4 / 255, blue: 201 / 255)
    private let yellowDot = Color(red: 1, green: 0.918, blue: 0)

    private var series: [(CGFloat, CGFloat)] {
        guard !scores.isEmpty else { return [] }
        let maxV = CGFloat(max(1, scores.max() ?? 1))
        if scores.count == 1 {
            let y = CGFloat(scores[0]) / maxV
            return [(0, y), (1, y)]
        }
        let lastIndex = scores.count - 1
        return scores.enumerated().map { idx, v in
            let x = CGFloat(idx) / CGFloat(lastIndex)
            let y = CGFloat(v) / maxV
            return (x, y)
        }
    }

    private var chartMaxScore: Int {
        max(1, scores.max() ?? 1)
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let plotX = w * 44 / 350
            let plotY = h * 38 / 260
            let plotW = w * 276 / 350
            let plotH = h * 144 / 260
            let plotFrameH = h * 188 / 260

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(blueLine, lineWidth: 2)
                    .frame(width: plotW, height: plotFrameH)
                    .offset(x: plotX, y: plotY)

                ForEach(0..<7, id: \.self) { i in
                    Path { p in
                        let y = plotY + CGFloat(i) * (plotH / 6)
                        p.move(to: CGPoint(x: plotX, y: y))
                        p.addLine(to: CGPoint(x: plotX + plotW, y: y))
                    }
                    .stroke(blueLine.opacity(0.22), lineWidth: 2)
                }

                ForEach(0..<6, id: \.self) { i in
                    Path { p in
                        let x = plotX + CGFloat(i) * (plotW / 5)
                        p.move(to: CGPoint(x: x, y: plotY))
                        p.addLine(to: CGPoint(x: x, y: plotY + plotH))
                    }
                    .stroke(blueLine.opacity(0.22), lineWidth: 2)
                }

                let pts = series.map { t -> CGPoint in
                    CGPoint(
                        x: plotX + t.0 * plotW,
                        y: plotY + (1 - t.1) * plotH
                    )
                }

                if pts.count >= 2 {
                    Path { p in
                        guard let first = pts.first else { return }
                        p.move(to: first)
                        for pt in pts.dropFirst() {
                            p.addLine(to: pt)
                        }
                    }
                    .stroke(pinkLine, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                }

                ForEach(Array(pts.enumerated()), id: \.offset) { index, pt in
                    if index == pts.count - 1 {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 7, height: 7)
                            .overlay(Circle().stroke(yellowDot, lineWidth: 1))
                            .position(pt)
                    } else {
                        Circle()
                            .fill(yellowDot)
                            .frame(width: 5, height: 5)
                            .position(pt)
                    }
                }

                axisLabels(
                    plotX: plotX,
                    plotY: plotY,
                    plotW: plotW,
                    plotH: plotH,
                    totalW: w,
                    totalH: h,
                    scores: scores,
                    maxScore: chartMaxScore
                )
            }
        }
    }

    private func axisLabels(
        plotX: CGFloat,
        plotY: CGFloat,
        plotW: CGFloat,
        plotH: CGFloat,
        totalW: CGFloat,
        totalH: CGFloat,
        scores: [Int],
        maxScore: Int
    ) -> some View {
        let n = max(1, scores.count)
        let xLabs: [String] = (0..<7).map { i in
            let v = Int(round(CGFloat(i) * CGFloat(n - 1) / 6))
            return "\(v + 1)"
        }
        let steps = 7
        let yLabs: [String] = (0...steps).map { step in
            let v = Int(round(Double(maxScore) * Double(steps - step) / Double(steps)))
            return "\(v)"
        }

        return ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                ForEach(xLabs.indices, id: \.self) { i in
                    Text(verbatim: xLabs[i])
                        .font(.audex(10))
                        .foregroundStyle(Color.white.opacity(0.4))
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(width: plotW)
            .offset(x: plotX, y: plotY + plotH + 6)

            VStack(alignment: .trailing, spacing: 0) {
                ForEach(yLabs.indices, id: \.self) { i in
                    Text(verbatim: yLabs[i])
                        .font(.audex(10))
                        .foregroundStyle(Color.white.opacity(0.4))
                        .frame(height: max(10, plotH / CGFloat(yLabs.count - 1)), alignment: .center)
                }
            }
            .frame(width: 34)
            .offset(x: max(4, plotX - 38), y: plotY - 4)
        }
    }
}

private struct StatisticsScrollBounceModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.scrollBounceBehavior(.basedOnSize, axes: .vertical)
        } else {
            content
        }
    }
}

#Preview("Статистика") {
    ScaledFigmaScreen {
        ZStack {
            FigmaSecondaryTabBackground()
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)
            StatisticsScreenView()
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
    }
}
