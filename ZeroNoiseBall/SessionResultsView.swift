import SwiftUI

/// Экран итогов сессии (Frame 94052, 390×844 по Figma/CSS).
struct SessionResultsView: View {
    let breakdown: SessionScoreBreakdown
    let onBank: () -> Void
    let onAgain: () -> Void

    private let pink = Color(red: 1, green: 4 / 255, blue: 201 / 255)
    private let breakdownText = Color(red: 1, green: 112 / 255, blue: 224 / 255) // #FF70E0
    private let panelFill = Color(red: 12 / 255, green: 8 / 255, blue: 42 / 255)

    private var scoreGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1, green: 234 / 255, blue: 0),
                Color(red: 251 / 255, green: 183 / 255, blue: 5 / 255)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var buttonTextGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1, green: 234 / 255, blue: 0),
                Color(red: 251 / 255, green: 183 / 255, blue: 5 / 255)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var cardEdgeGlow: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0, green: 102 / 255, blue: 1).opacity(0.85),
                pink.opacity(0.65)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var bonusColumnText: String {
        breakdown.hadCleanSession ? "1.5" : "0"
    }

    var body: some View {
        ZStack(alignment: .top) {
            // Rectangle 13 — затемнение арены
            Color.black.opacity(0.8)
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)

            // Group 13: декоративный корпус 391×586 (image 20 + image 21 по макету)
            sessionResultsCardShell
                .frame(width: 391, height: 586)
                .offset(y: 129)

            VStack(spacing: 0) {
                sessionResultsHeader
                    .frame(width: 364, height: 57)

                Spacer().frame(height: 98)

                scoreGlowStack
                    .frame(height: 115)

                Spacer().frame(height: 6)

                Text(verbatim: "POINTS")
                    .font(.audex(25))
                    .foregroundStyle(scoreGradient)

                Spacer().frame(height: 13)

                breakdownStrip

                Spacer().frame(height: 63)

                toBankButton

                Spacer().frame(height: 17)

                playAgainButton

                Spacer(minLength: 0)

                Color.clear.frame(height: 24)
            }
            .frame(width: FigmaScreen.width, height: FigmaScreen.height, alignment: .top)
            .padding(.top, 72)
        }
        .frame(width: FigmaScreen.width, height: FigmaScreen.height)
    }

    // MARK: - Каркас карточки (аналог image 20 / 21)

    private var sessionResultsCardShell: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(panelFill.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(cardEdgeGlow, lineWidth: 2)
                )
                .shadow(color: Color(red: 0, green: 102 / 255, blue: 1).opacity(0.35), radius: 18, y: 0)
                .shadow(color: pink.opacity(0.25), radius: 14, y: 4)

            VStack(spacing: 0) {
                LinearGradient(
                    colors: [
                        panelFill.opacity(0.95),
                        panelFill.opacity(0.55),
                        Color.black.opacity(0.35)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 293)

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.35),
                        panelFill.opacity(0.55),
                        panelFill.opacity(0.95)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 293)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    // MARK: - Group 17

    private var sessionResultsHeader: some View {
        ZStack {
            Image("Group 7")
                .resizable()
                .scaledToFill()
                .frame(width: 364, height: 57)
                .clipped()
                .shadow(color: pink.opacity(0.55), radius: 12, y: 0)

            Text(verbatim: "SESSION RESULTS")
                .font(.audex(25))
                .foregroundStyle(pink)
        }
    }

    // MARK: - Крупный счёт (двойной слой + blur)

    private var scoreGlowStack: some View {
        let value = "\(breakdown.finalPoints)"
        return ZStack {
            Text(verbatim: value)
                .font(.audex(100))
                .foregroundStyle(scoreGradient)
                .blur(radius: 4.6)

            Text(verbatim: value)
                .font(.audex(100))
                .foregroundStyle(scoreGradient)
        }
    }

    // MARK: - Group 16

    private var breakdownStrip: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(red: 15 / 255, green: 3 / 255, blue: 53 / 255).opacity(0.45))

            HStack(spacing: 0) {
                Text(verbatim: "Base: \(breakdown.basePoints)")
                    .font(.audex(15))
                    .foregroundStyle(breakdownText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(pink)
                    .frame(width: 1, height: 33.5)

                Text(verbatim: "Bonus: \(bonusColumnText)")
                    .font(.audex(15))
                    .foregroundStyle(breakdownText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(pink)
                    .frame(width: 1, height: 33.5)

                Text(verbatim: "Penalty: \(breakdown.defrostCount)")
                    .font(.audex(15))
                    .foregroundStyle(breakdownText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 4)
        }
        .frame(width: 260, height: 47)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(pink, lineWidth: 1)
        )
    }

    // MARK: - Кнопки (Group 14 / 15)

    private var toBankButton: some View {
        Button(action: {
            GameFeedback.shared.playButtonTap()
            onBank()
        }) {
            ZStack {
                Image("image 18")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 200, height: 64)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1, green: 234 / 255, blue: 0),
                                        Color(red: 251 / 255, green: 183 / 255, blue: 5 / 255)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                lineWidth: 2
                            )
                    )

                Text(verbatim: "TO BANK")
                    .font(.audex(20))
                    .foregroundStyle(buttonTextGradient)
            }
            .frame(width: 200, height: 64)
        }
        .buttonStyle(.plain)
    }

    private var playAgainButton: some View {
        Button(action: {
            GameFeedback.shared.playButtonTap()
            onAgain()
        }) {
            ZStack {
                Image("image 18")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 240, height: 77)

                Text(verbatim: "PLAY AGAIN")
                    .font(.audex(25))
                    .foregroundStyle(buttonTextGradient)
            }
            .frame(width: 240, height: 77)
        }
        .buttonStyle(.plain)
    }
}
