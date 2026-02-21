
import SwiftUI

class EventSkillsRankingsList: ObservableObject {
    @Published var rankings_indexes: [Int]

    init(rankings_indexes: [Int] = []) {
        self.rankings_indexes = rankings_indexes.sorted()
    }
}

struct EventSkillsRankings: View {

    @EnvironmentObject var settings: UserSettings

    @State var event: Event
    @State var teams_map: [String: String]
    @State var event_skills_rankings_list: EventSkillsRankingsList
    @State private var showLoading = true
    @State private var teamNumberQuery = ""

    // MARK: - Search

    var searchResults: [Int] {
        let base = event_skills_rankings_list.rankings_indexes
        guard !teamNumberQuery.isEmpty else { return base }

        return base.filter {
            (event.get_team(id: team_ranking(rank: $0).team.id) ?? Team())
                .number
                .lowercased()
                .contains(teamNumberQuery.lowercased())
        }
    }

    init(event: Event, teams_map: [String: String]) {
        self.event = event
        self.teams_map = teams_map
        self.event_skills_rankings_list = EventSkillsRankingsList()
    }

    // MARK: - Data

    func fetch_rankings() {
        DispatchQueue.global(qos: .userInteractive).async {
            event.fetch_skills_rankings()
            let indexes = Array(event.skills_rankings.indices)

            DispatchQueue.main.async {
                self.event_skills_rankings_list = EventSkillsRankingsList(rankings_indexes: indexes)
                self.showLoading = false
            }
        }
    }

    func team_ranking(rank: Int) -> TeamSkillsRanking {
        event.skills_rankings[rank]
    }

    // MARK: - Row UI

    private func row(for rank: Int) -> some View {
        let ranking = team_ranking(rank: rank)
        let team = event.get_team(id: ranking.team.id) ?? Team()

        return ZStack(alignment: .topTrailing) {

            // Card
            VStack(alignment: .leading, spacing: 14) {

                // Team header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(team.number)
                            .font(.system(size: 20, weight: .bold))

                        Text(team.name)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()
                }

                Divider()

                // Skills layout
                HStack(alignment: .center) {

                    // Programming
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Programming")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("\(ranking.programming_score)")
                            .font(.system(size: 20, weight: .bold))

                        Text("\(ranking.programming_attempts) attempts")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    // Driver
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Driver")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("\(ranking.driver_score)")
                            .font(.system(size: 20, weight: .bold))

                        Text("\(ranking.driver_attempts) attempts")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    // Combined (PRIMARY)
                    VStack(alignment: .trailing, spacing: 6) {
                        Text("Combined")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("\(ranking.combined_score)")
                            .font(.system(size: 30, weight: .bold)) // ⬅️ BIGGER
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(UIColor.systemBackground))
                    .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
            )

            // Rank overlay (more translucent)
            Text("#\(ranking.rank)")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.primary)
                .opacity(0.6) // ⬅️ MORE TRANSLUCENT
                .padding(12)
        }
        .padding(.vertical, 6)
    }

    // MARK: - Body

    var body: some View {
        VStack {
            if showLoading {
                ProgressView().padding()
                Spacer()
            }
            else if event.skills_rankings.isEmpty {
                NoData()
            }
            else {
                NavigationView {
                    List {
                        ForEach(searchResults, id: \.self) { rank in
                            row(for: rank)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets())
                                .padding(.horizontal)
                        }
                    }
                    .listStyle(.plain)
                }
                .navigationViewStyle(.stack)
                .searchable(text: $teamNumberQuery, prompt: "Enter a team number…")
                .tint(settings.topBarContentColor())
            }
        }
        .task { fetch_rankings() }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Skills Rankings")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundColor(settings.topBarContentColor())
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
    }
}

// MARK: - Preview

struct EventSkillsRankings_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            EventSkillsRankings(event: Event(), teams_map: [:])
        }
    }
}
