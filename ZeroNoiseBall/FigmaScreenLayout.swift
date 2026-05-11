import SwiftUI

/// Макет из Figma: 390×844.
enum FigmaScreen {
    static let width: CGFloat = 390
    static let height: CGFloat = 844
}

/// Градиентный фон для вкладок, где полноэкранный PNG из Figma уже содержит нарисованный UI:
/// подкладывать такой ассет под SwiftUI-вёрстку нельзя — получается «двойной» интерфейс.
struct FigmaSecondaryTabBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 6 / 255, green: 10 / 255, blue: 46 / 255),
                Color(red: 11 / 255, green: 4 / 255, blue: 52 / 255),
                Color(red: 18 / 255, green: 8 / 255, blue: 62 / 255)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

struct ScaledFigmaScreen<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / FigmaScreen.width, geo.size.height / FigmaScreen.height)
            content()
                .frame(width: FigmaScreen.width, height: FigmaScreen.height)
                .scaleEffect(scale, anchor: .center)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }
}
