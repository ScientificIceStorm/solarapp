import SwiftUI

class NavigationBarManager: ObservableObject {
    @Published var title: String
    init(title: String) {
        self.title = title
    }
}
struct StartupLoadingOverlay<Content: View>: View {
    let content: Content

    @State private var isLoading = true
    @State private var progress: Double = 0

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            content
                .disabled(isLoading)

            if isLoading {
                VStack(spacing: 14) {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                        .frame(width: 220)

                    Text("\(Int(progress * 100))%")
                        .font(.caption)
                }
                .padding(22)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .transition(.opacity)
                .zIndex(999)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isLoading)
        .task {
            // fake progress example; replace with your real preload work if you want
            for i in 0...100 {
                progress = Double(i) / 100.0
                try? await Task.sleep(nanoseconds: 15_000_000)
            }
            isLoading = false
        }
    }
}

struct RootView: View {

    @ObservedObject var wcSession = WatchSession()

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController

    @StateObject var navigation_bar_manager = NavigationBarManager(title: "Home")

    @State private var tab_selection = 0
    @State private var lookup_type = 0 // 0 is teams, 1 is events
    @State private var rankings_mode = 0   // 0 = world, 1 = trueskill
    
    var body: some View {

        TabView(selection: $tab_selection) {

            // MARK: - HOME
            NavigationStack {
                Favorites(tab_selection: $tab_selection, lookup_type: $lookup_type)
                    .environmentObject(wcSession)
                    .environmentObject(favorites)
                    .environmentObject(settings)
                    .environmentObject(dataController)
                    .environmentObject(navigation_bar_manager)
                    .navigationBarHidden(true)
            }
            .tabItem {
                if UserSettings.getMinimalistic() {
                    Image(systemName: "sparkles")
                } else {
                    Label("Home", systemImage: "sparkles")
                }
            }
            .tag(0)

            // MARK: - RANKINGS (COMBINED)
            // MARK: - RANKINGS (combined)

            NavigationStack {

                VStack(spacing: 0) {

                    Picker("", selection: $rankings_mode) {
                        Text("World Skills").tag(0)
                        Text("TrueSkill").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding()

                    if rankings_mode == 0 {
                        WorldSkillsRankings()
                    } else {
                        TrueSkillRankings()
                    }
                }
                .environmentObject(favorites)
                .environmentObject(settings)
                .environmentObject(dataController)
                .environmentObject(navigation_bar_manager)
                .navigationBarHidden(true)
            }
            .tabItem {
                Label("Rankings", systemImage: "chart.bar.fill")
            }
            .tag(1)

            // MARK: - LOOKUP
            NavigationStack {
                Lookup(lookup_type: $lookup_type)
                    .environmentObject(wcSession)
                    .environmentObject(favorites)
                    .environmentObject(settings)
                    .environmentObject(dataController)
                    .environmentObject(navigation_bar_manager)
                    .navigationBarHidden(true)
            }
            .tabItem {
                if UserSettings.getMinimalistic() {
                    Image(systemName: "magnifyingglass.circle.fill")
                } else {
                    Label("Lookup", systemImage: "magnifyingglass.circle.fill")
                }
            }
            .tag(2)

            // MARK: - SETTINGS
            NavigationStack {
                Settings()
                    .environmentObject(favorites)
                    .environmentObject(settings)
                    .environmentObject(dataController)
                    .environmentObject(navigation_bar_manager)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackground(.visible, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .principal) {
                            Text("Settings")
                                .font(.system(size: 19, weight: .medium))
                                .foregroundColor(.primary) // ✅ NOT white
                        }
                    }
            }
            .tabItem {
                if UserSettings.getMinimalistic() {
                    Image(systemName: "slider.horizontal.3")
                } else {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
            }
            .tag(3)
        }
        .tint(settings.buttonColor())
        .safeAreaInset(edge: .bottom) {
            // ✅ adds padding ABOVE the tab icons (so content doesn’t “slam” into it)
            Color.clear.frame(height: 10)
        }
        .onAppear {
            applyTransparentBars()
        }
    }

    // MARK: - Appearance

    private func applyTransparentBars() {

        // ===== TAB BAR (bottom) =====
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithTransparentBackground()

        tabBarAppearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
        tabBarAppearance.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.25)

        // ✅ makes icons/text use normal system colors (not forced white)
        tabBarAppearance.stackedLayoutAppearance.normal.iconColor = UIColor.secondaryLabel
        tabBarAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: UIColor.secondaryLabel
        ]

        tabBarAppearance.stackedLayoutAppearance.selected.iconColor = UIColor.label
        tabBarAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: UIColor.label
        ]

        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance

        // ===== NAV BAR (top) =====
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()

        navAppearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
        navAppearance.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.20)

        // ✅ not white
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.label
        ]

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
    }
}

struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
    }
}
