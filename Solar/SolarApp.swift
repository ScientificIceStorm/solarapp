
import os
import SwiftUI

// MARK: - Globals

let API = SolarAPI()
let activities = SolarActivityController()

// MARK: - UIKit helpers

#if canImport(UIKit)
extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}
#endif

// MARK: - Custom Alignments

struct CustomCenter: AlignmentID {
    static func defaultValue(in context: ViewDimensions) -> CGFloat {
        context[HorizontalAlignment.center]
    }
}

extension HorizontalAlignment {
    static let customCenter = HorizontalAlignment(CustomCenter.self)
}

// MARK: - Shake Detection

struct ShakableViewRepresentable: UIViewControllerRepresentable {
    let onShake: () -> Void

    final class ShakeableViewController: UIViewController {
        var onShake: (() -> Void)?

        override func motionBegan(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake {
                onShake?()
            }
        }
    }

    func makeUIViewController(context: Context) -> ShakeableViewController {
        let vc = ShakeableViewController()
        vc.onShake = onShake
        return vc
    }

    func updateUIViewController(_ uiViewController: ShakeableViewController, context: Context) {}
}

extension View {
    func onShake(_ action: @escaping () -> Void) -> some View {
        overlay(
            ShakableViewRepresentable(onShake: action)
                .allowsHitTesting(false)
        )
    }
}

// MARK: - App Info Helpers

extension UIApplication {
    static var appVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    static var appBuildNumber: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    }
}

// MARK: - Safe Collection Access

extension Collection where Indices.Iterator.Element == Index {
    subscript(safe index: Index) -> Iterator.Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - LazyView

struct LazyView<Content: View>: View {
    let build: () -> Content
    init(_ build: @escaping () -> Content) { self.build = build }
    var body: Content { build() }
}

// MARK: - UI Helpers

struct BulletList: View {
    var listItems: [String]
    var listItemSpacing: CGFloat? = nil
    var bullet: String = "•"
    var bulletWidth: CGFloat? = nil
    var bulletAlignment: Alignment = .leading

    var body: some View {
        VStack(alignment: .leading, spacing: listItemSpacing) {
            ForEach(listItems, id: \.self) { item in
                HStack(alignment: .top) {
                    Text(bullet)
                        .frame(width: bulletWidth, alignment: bulletAlignment)
                    Text(item)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct NoData: View {
    var body: some View {
        VStack {
            Image(systemName: "xmark.bin.fill")
                .font(.system(size: 30))
                .foregroundColor(.secondary)
            Spacer().frame(height: 5)
            Text("No data")
                .foregroundColor(.secondary)
        }
    }
}

struct ImportingData: View {
    var body: some View {
        ProgressView()
            .font(.system(size: 30))
            .tint(.secondary)
        Spacer().frame(height: 5)
        Text("Importing Data")
            .foregroundColor(.secondary)
    }
}

//
// MARK: - 🚀 APP ENTRY POINT (THIS FIXES _main)
//
//
// MARK: - 🚀 APP ENTRY POINT
//

@main
struct SolarApp: App {
    @AppStorage("didRunInitialPreload") private var didRunInitialPreload = false
    @StateObject var wcSession = WatchSession()
    @StateObject var settings = UserSettings()
    @StateObject var favorites = FavoriteStorage(
        favorite_teams: [],
        favorite_events: []
    )
    @StateObject var dataController = SolarDataController()
    @StateObject var navigationBarManager = NavigationBarManager(title: "")

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(wcSession)
                .environmentObject(settings)
                .environmentObject(favorites)
                .environmentObject(dataController)
                .environmentObject(navigationBarManager)
                .task {
                    await preloadAppData()
                }
        }
    }

    // MARK: - Preload API Data (Non-Blocking)

    private func preloadAppData() async {

        #if DEBUG
        print("Debug configuration")
        #else
        print("Release configuration")
        #endif

        if Bundle.main.path(forResource: "Config", ofType: "plist") == nil {
            let logger = Logger(
                subsystem: Bundle.main.bundleIdentifier ?? "Solar",
                category: "Production"
            )
            logger.warning("Production API keys inaccessible!")
        }

        wcSession.updateFavorites()

        await Task.detached(priority: .userInitiated) {

            // API caches
            API.generate_season_id_map()
            API.update_world_skills_cache()
            API.update_vrc_data_analysis_cache()

            // 🔥 PRELOAD BANNERS (limit to 5)
            let skus = favorites.favorite_events.prefix(5)

            for sku in skus {
                if !EventBannerCache.shared.hasImage(for: sku) {

                    let tempEvent = Event(sku: sku)
                    tempEvent.fetch_info()

                    let bannerGenerator = BannerGenerator()
                    bannerGenerator.generate(for: tempEvent)
                }
            }

        }.value
    }
}
