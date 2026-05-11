import SwiftUI

/// Нижняя панель навигации (Group 36). Белая полоска индикатора — в `RootShellView` у края экрана.
struct BottomNavigationBarView: View {
    enum Tab: Int, CaseIterable, Identifiable {
        case arena, lab, stats, settings
        var id: Int { rawValue }
    }

    @Binding var selectedTab: Tab

    private let barWidth: CGFloat = 316
    private let barHeight: CGFloat = 57

    private let tabIconNames = [
        "target-svgrepo-com (1) 1",
        "chemical-lab-svgrepo-com 1",
        "bar-chart-alt-svgrepo-com 1",
        "gear-fill-svgrepo-com 1"
    ]

    var body: some View {
        ZStack {
            navBackground
                .zIndex(0)

            HStack(spacing: 0) {
                ForEach(Array(zip(Tab.allCases, tabIconNames)), id: \.0.id) { tab, imageName in
                    tabButton(tab, imageName: imageName)
                        .frame(maxWidth: .infinity)
                }
            }
            .zIndex(1)
            .padding(.horizontal, 4)
            .padding(.top, 6)
        }
        .frame(width: barWidth, height: barHeight)
    }

    private var navBackground: some View {
        Image("Group 36")
            .resizable()
            .scaledToFill()
            .frame(width: barWidth, height: barHeight)
            .clipped()
    }

    /// Жёлтый для неактивных вкладок (как в макете, полностью непрозрачный).
    private static let yellowAccent = Color(red: 1, green: 0.918, blue: 0)
    /// Активная вкладка — акцент `#FF04C9`.
    private static let selectedTabAccent = Color(red: 1, green: 4 / 255, blue: 201 / 255)

    private func tabButton(_ tab: Tab, imageName: String) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            GameFeedback.shared.playButtonTap()
            selectedTab = tab
        } label: {
            Image(imageName)
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .frame(width: 32, height: 32)
                .foregroundStyle(isSelected ? Self.selectedTabAccent : Self.yellowAccent)
                .scaleEffect(isSelected ? 1.06 : 1)
        }
        .buttonStyle(.plain)
    }
}
