
import SwiftUI

// MARK: - Rankings Index Model (unchanged)

class EventDivisionRankingsList: ObservableObject {
    @Published var rankings_indexes: [Int]

    init(rankings_indexes: [Int] = []) {
        self.rankings_indexes = rankings_indexes.sorted()
    }

    func sort_by(option: Int, event: Event, division: Division) {
        var sorted = [Int]()
        let teamRatings = Array(event.team_performance_ratings[division]!.values)
        let rankings = event.rankings[division] ?? []

        switch option {
        case 0: // Rank
            sorted = Array(rankings.indices)

        case 1: // OPR
            sorted = teamRatings.sorted { $0.opr < $1.opr }
                .compactMap { r in rankings.firstIndex { $0.team.id == r.team.id } }

        case 2: // DPR
            sorted = teamRatings.sorted { $0.dpr > $1.dpr }
                .compactMap { r in rankings.firstIndex { $0.team.id == r.team.id } }

        case 3: // CCWM
            sorted = teamRatings.sorted { $0.ccwm < $1.ccwm }
                .compactMap { r in rankings.firstIndex { $0.team.id == r.team.id } }

        case 4: // AP
            sorted = rankings.sorted { $0.ap < $1.ap }
                .compactMap { r in rankings.firstIndex { $0.team.id == r.team.id } }

        case 5: // SP
            sorted = rankings.sorted { $0.sp < $1.sp }
                .compactMap { r in rankings.firstIndex { $0.team.id == r.team.id } }

        default:
            break
        }

        self.rankings_indexes = sorted
    }
}

// MARK: - Main View

struct EventDivisionRankings: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager

    @State var event: Event
    @State var division: Division
    @State var teams_map: [String: String]

    @State private var rankingsList = EventDivisionRankingsList()
    @State private var showLoading = true
    @State private var sortOption = 0
    @State private var search = ""

    var filteredIndexes: [Int] {
        let base = Array(rankingsList.rankings_indexes.reversed())
        guard !search.isEmpty else { return base }

        return base.filter {
            let teamId = teamRanking($0).team.id
            return (teams_map[String(teamId)] ?? "")
                .lowercased()
                .contains(search.lowercased())
        }
    }


    func teamRanking(_ idx: Int) -> TeamRanking {
        event.rankings[division]![idx]
    }

    // MARK: - Body

    var body: some View {
        VStack {

            // Sort picker
            Picker("Sort", selection: $sortOption) {
                Text("Rank").tag(0)
                Text("WP").tag(4)
                Text("SP").tag(5)
                Text("OPR").tag(1)
                Text("DPR").tag(2)
                Text("CCWM").tag(3)
            }
            .pickerStyle(.segmented)
            .padding()
            .onChange(of: sortOption) {
                rankingsList.sort_by(option: $0, event: event, division: division)
            }

            if showLoading {
                ProgressView().padding()
                Spacer()
            } else {
                List {
                    ForEach(filteredIndexes, id: \.self) { idx in
                        rankingRow(rank: idx)
                    }
                }
                .listStyle(.plain)
                .searchable(text: $search, prompt: "Enter a team number…")
            }
        }
        .task {
            try? event.calculate_team_performance_ratings(division: division)
            event.fetch_rankings(division: division)

            rankingsList = EventDivisionRankingsList(
                rankings_indexes: Array((event.rankings[division] ?? []).indices)
            )
            showLoading = false
        }
        .onAppear {
            navigation_bar_manager.title = "\(division.name) Rankings"
        }
    }

    // MARK: - Ranking Row (NEW DESIGN)

    @ViewBuilder
    func rankingRow(rank idx: Int) -> some View {
        let r = teamRanking(idx)
        let perf = event.team_performance_ratings[division]?[r.team.id]

        NavigationLink {
            EventTeamMatches(
                teams_map: $teams_map,
                event: event,
                team: Team(id: r.team.id, fetch: false),
                division: division
            )
            .environmentObject(settings)
            .environmentObject(dataController)
        } label: {
            HStack(alignment: .top, spacing: 14) {

                // BIG RANK NUMBER
                Text("#\(r.rank)")
                    .font(.system(size: 42, weight: .bold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundColor(.secondary)
                    .opacity(0.8)
                    .frame(width: 64, alignment: .leading)

                VStack(alignment: .leading, spacing: 6) {

                    // Team header
                    HStack {
                        Text(teams_map[String(r.team.id)] ?? "")
                            .font(.system(size: 20, weight: .bold))

                        if favorites.favorite_teams.contains(
                            teams_map[String(r.team.id)] ?? ""
                        ) {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                        }
                    }

                    Text((event.get_team(id: r.team.id) ?? Team()).name)
                        .font(.footnote)
                        .foregroundColor(.secondary)

                    // WLT badge
                    Text("\(r.wins)–\(r.losses)–\(r.ties)")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(8)

                    // Stats grid
                    HStack(spacing: 16) {

                        statHighlight("WP", r.wp)
                        statHighlight("AP", r.ap)
                        statHighlight("SP", r.sp)

                        statMuted("OPR", perf?.opr)
                        statMuted("DPR", perf?.dpr)
                        statMuted("CCWM", perf?.ccwm)
                    }
                }

                Spacer()
            }
            .padding(.vertical, 14)
        }
    }

    // MARK: - Stat helpers

    func statHighlight(_ label: String, _ value: Int) -> some View {
        VStack(alignment: .leading) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text("\(value)")
                .font(.system(size: 16, weight: .bold))
        }
    }

    func statMuted(_ label: String, _ value: Double?) -> some View {
        VStack(alignment: .leading) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value == nil ? "—" : displayRoundedTenths(number: value!))
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
