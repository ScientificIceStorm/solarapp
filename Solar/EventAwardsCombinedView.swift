import SwiftUI

struct EventAwardsCombinedView: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let event: Event
    let divisions: [String]   // "id&&name"

    private func parseDivision(_ s: String) -> Division {
        let parts = s.split(separator: "&&")
        return Division(
            id: Int(parts.first ?? "0") ?? 0,
            name: parts.count > 1 ? String(parts[1]) : "Division"
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // HEADER
                VStack(alignment: .leading, spacing: 6) {
                    Text("Awards")
                        .font(.system(size: 28, weight: .bold))

                    Text(event.name)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)

                // ALL DIVISIONS INLINE
                ForEach(divisions, id: \.self) { divString in
                    let division = parseDivision(divString)

                    VStack(alignment: .leading, spacing: 8) {

                        // Division title
                        Text(division.name)
                            .font(.system(size: 20, weight: .bold))
                            .padding(.horizontal)

                        // Actual awards view (existing, proven)
                        EventDivisionAwards(
                            event: event,
                            division: division
                        )
                        .environmentObject(settings)
                        .environmentObject(dataController)
                        .padding(.horizontal)
                    }
                }

                Spacer(minLength: 20)
            }
            .padding(.vertical)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Awards")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(settings.topBarContentColor())
            }
        }
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
    }
}
