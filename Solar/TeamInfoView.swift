import SwiftUI
import CoreData

struct TeamInfoView: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    @State var teamNumber: String

    // Default page
    @State private var selectedView: Int = (UserSettings.getTeamInfoDefaultPage() == "statistics" ? 1 : 0)

    var body: some View {
        ZStack {
            // Background should NOT intercept touches
            MetaScoutMountainsBackground()
                .environmentObject(settings)
                .allowsHitTesting(false)

            VStack(spacing: 12) {

                // Picker MUST be above everything
                Picker("Team Information", selection: $selectedView) {
                    Text("Events").tag(0)
                    Text("Statistics").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 10)
                .zIndex(10)
                .contentShape(Rectangle())
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.black.opacity(0.25))
                )
                .padding(.horizontal)

                // Content
                Group {
                    if selectedView == 0 {
                        TeamEventsView(team_number: teamNumber)
                            .environmentObject(wcSession)
                            .environmentObject(settings)
                            .environmentObject(dataController)
                    } else {
                        TeamLookup(team_number: teamNumber, editable: false, fetch: true)
                            .environmentObject(wcSession)
                            .environmentObject(settings)
                            .environmentObject(dataController)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .zIndex(0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Team Info")
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundColor(settings.topBarContentColor())
            }
        }
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
    }
}
