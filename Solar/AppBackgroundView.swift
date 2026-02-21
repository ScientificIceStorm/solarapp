import SwiftUI

struct AppBackgroundView: View {

    @EnvironmentObject var bg: AppBackgroundManager

    var body: some View {
        GeometryReader { geo in
            let y = geo.frame(in: .global).minY

            ZStack {
                // ✅ 1) If user picked a photo → use it
                if let ui = bg.userImage {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()

                // ✅ 2) Otherwise use your built-in background asset
                } else {
                    Image(bg.selected.assetName)
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(
                width: geo.size.width,
                height: geo.size.height + (y > 0 ? y : 0)
            )
            .offset(y: (y > 0 ? -y : 0))
            .clipped()
            .overlay(
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.12),
                        Color.black.opacity(0.22),
                        Color.black.opacity(0.52)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .ignoresSafeArea()
    }
}
