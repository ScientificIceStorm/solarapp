import SwiftUI

struct CombinedRankingsView: View {
    
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager
    
    @State private var mode: Mode = .world
    
    enum Mode: String, CaseIterable {
        case world = "World Skills"
        case trueSkill = "TrueSkill"
    }
    
    var body: some View {
        ZStack {
            
            MetaScoutMountainsBackground()
                .environmentObject(settings)
                .allowsHitTesting(false)
            
            VStack(spacing: 0) {
                
                // Main content fills screen
                Group {
                    if mode == .world {
                        WorldSkillsRankings()
                            .environmentObject(settings)
                            .environmentObject(favorites)
                            .environmentObject(navigation_bar_manager)
                    } else {
                        TrueSkillRankings()
                            .environmentObject(settings)
                            .environmentObject(favorites)
                            .environmentObject(navigation_bar_manager)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // 🔥 Bottom segmented control
                Picker("", selection: $mode) {
                    Text("World Skills").tag(Mode.world)
                    Text("TrueSkill").tag(Mode.trueSkill)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 14)
                .background(
                    Color.black.opacity(0.35)
                        .blur(radius: 10)
                )
            }
        }
        .onAppear {
            navigation_bar_manager.title = "Rankings"
        }
    }
}
