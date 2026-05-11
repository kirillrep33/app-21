import SwiftUI

struct RootShellView: View {
    @State private var selectedTab: BottomNavigationBarView.Tab = .arena

    /// Поднимает таббар выше (больше зазор до белой полоски у края экрана).
    private let bottomNavigationLift: CGFloat = 52

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Group {
                    if selectedTab == .arena {
                        Image("Frame 94043")
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    } else {
                        FigmaSecondaryTabBackground()
                            .frame(width: geo.size.width, height: geo.size.height)
                    }
                }

                ScaledFigmaScreen {
                    ZStack {
                        Color.clear

                        tabContent

                        VStack {
                            Spacer(minLength: 0)
                            BottomNavigationBarView(selectedTab: $selectedTab)
                                .offset(y: -bottomNavigationLift)
                        }
                    }
                    .frame(width: FigmaScreen.width, height: FigmaScreen.height)
                }
            }
            .overlay(alignment: .bottom) {
                Capsule()
                    .fill(Color.white)
                    .frame(width: homeIndicatorPillWidth(screenWidth: geo.size.width), height: 5)
                    .padding(.bottom, 0)
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }

    /// Ширина полоски в духе макета 134 @ 390, масштабируется по ширине экрана.
    private func homeIndicatorPillWidth(screenWidth: CGFloat) -> CGFloat {
        min(max(120, 134 * (screenWidth / FigmaScreen.width)), screenWidth - 48)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .arena:
            ArenaScreenView(onBankToLab: { selectedTab = .lab })
        case .lab:
            LaboratoryScreenView()
        case .stats:
            StatisticsScreenView()
        case .settings:
            SettingsScreenView()
        }
    }
}

// MARK: - Previews

#Preview("Арена и панель навигации") {
    RootShellView()
}
