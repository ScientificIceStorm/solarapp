
import SwiftUI

// MARK: - Transparent Card (NO fill)

fileprivate extension View {
    func clearCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(Color.clear) // ✅ fully transparent
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
    }
}

// MARK: - Background

struct EventTeamsParallaxBackground: View {
    @EnvironmentObject var settings: UserSettings

    var body: some View {
        GeometryReader { geo in
            let y = geo.frame(in: .global).minY

            Group {
                if let ui = settings.backgroundUIImage {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(settings.selectedBackgroundAsset)
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height + (y > 0 ? y : 0))
            .offset(y: (y > 0 ? -y : 0))
            .clipped()
            .overlay(
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.22),
                        Color.black.opacity(0.33),
                        Color.black.opacity(0.55)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Sort Mode

enum EventTeamsSortMode: String, CaseIterable, Identifiable {
    case alpha = "A–Z"
    case trueskill = "TrueSkill"
    var id: String { rawValue }
}

// MARK: - TrueSkill Mini Cache Model

struct TeamSkillMini {
    var trueskill: Double = 0.0
    var tsRank: Int = 0
}

// MARK: - Event Teams View

struct EventTeams: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager

    @State var event: Event
    @State var division: Division?

    @Binding var teams_map: [String: String]
    @Binding var event_teams: [Team]

    @State private var event_teams_map = [String: Team]()
    @State var event_teams_list: [String]

    @State private var showLoading = true
    @State private var teamNumberQuery = ""

    @State private var sortMode: EventTeamsSortMode = .alpha

    @State private var skillsLoading = false
    @State private var teamSkills: [String: TeamSkillMini] = [:]

    // ✅ VERY IMPORTANT: global in-memory cache so it doesn't refetch when you go back/forward
    private static var globalTSCache: [String: TeamSkillMini] = [:]

    // MARK: - Title

    private var pageTitle: String {
        if let division { return "\(division.name) Teams" }
        return "Event Teams"
    }

    // MARK: - Helpers

    private func numericPart(_ s: String) -> Int {
        Int(s.filter(\.isNumber)) ?? 0
    }

    private func generateLocation(_ team: Team) -> String {
        [team.city, team.region, team.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
            .replacingOccurrences(of: "United States", with: "USA")
    }

    // MARK: - Sorting + Filtering

    private var sortedTeams: [String] {
        let list = event_teams_list

        switch sortMode {
        case .alpha:
            return list.sorted {
                let a = numericPart($0), b = numericPart($1)
                if a == b { return $0 < $1 }
                return a < b
            }

        case .trueskill:
            return list.sorted { a, b in
                let ar = teamSkills[a]?.tsRank ?? Int.max
                let br = teamSkills[b]?.tsRank ?? Int.max

                if ar == Int.max && br == Int.max {
                    let na = numericPart(a), nb = numericPart(b)
                    if na == nb { return a < b }
                    return na < nb
                }

                if ar != br { return ar < br }

                let ats = teamSkills[a]?.trueskill ?? -999999
                let bts = teamSkills[b]?.trueskill ?? -999999
                if ats != bts { return ats > bts }

                return a < b
            }
        }
    }

    private var searchResults: [String] {
        if teamNumberQuery.isEmpty { return sortedTeams }
        return sortedTeams.filter { $0.lowercased().contains(teamNumberQuery.lowercased()) }
    }

    // MARK: - Fetch (Teams list)

    private func fetch_event_teams_list() {
        DispatchQueue.global(qos: .userInteractive).async {

            if let division {
                if !event.rankings.keys.contains(division) {
                    event.fetch_rankings(division: division)
                }
                if event.rankings[division]?.isEmpty == true &&
                    !event.matches.keys.contains(division) {
                    event.fetch_matches(division: division)
                }
            }

            DispatchQueue.main.async {
                event_teams_list.removeAll()

                if let division,
                   let rankings = event.rankings[division],
                   !rankings.isEmpty {

                    for ranking in rankings {
                        if let num = teams_map[String(ranking.team.id)] {
                            event_teams_list.append(num)
                        }
                    }

                } else if let division,
                          let matches = event.matches[division] {

                    for match in matches {
                        let teams = match.red_alliance + match.blue_alliance
                        for t in teams {
                            let num = teams_map[String(t.id)] ?? ""
                            if !num.isEmpty && !event_teams_list.contains(num) {
                                event_teams_list.append(num)
                            }
                        }
                    }

                } else {
                    event_teams_list = event.teams.map { $0.number }
                }

                showLoading = false
            }
        }
    }

    // MARK: - FAST TrueSkill Loading (parallel + cached)

    private func seedFromGlobalCache(teamNums: [String]) {
        for num in teamNums {
            if let cached = Self.globalTSCache[num] {
                teamSkills[num] = cached
            }
        }
    }

    private func loadTrueSkillFAST() {
        if skillsLoading { return }

        let teamNums = event_teams_list
        if teamNums.isEmpty { return }

        // ✅ instantly fill what we already have
        seedFromGlobalCache(teamNums: teamNums)

        // ✅ only fetch missing
        let missing = teamNums.filter { Self.globalTSCache[$0] == nil }
        if missing.isEmpty { return }

        skillsLoading = true

        Task.detached(priority: .userInitiated) {

            var newMap: [String: TeamSkillMini] = [:]
            newMap.reserveCapacity(missing.count)

            // ✅ PARALLEL fetch
            await withTaskGroup(of: (String, TeamSkillMini?).self) { group in
                for num in missing {
                    group.addTask {
                        let t = Team(number: num)
                        if t.id == 0 { return (num, nil) }

                        let vrc = API.vrc_data_analysis_for(team: t, fetch_re_match_statistics: false)
                        let mini = TeamSkillMini(
                            trueskill: vrc.trueskill,
                            tsRank: (vrc.ts_ranking == 0 ? Int.max : vrc.ts_ranking)
                        )
                        return (num, mini)
                    }
                }

                for await (num, mini) in group {
                    if let mini { newMap[num] = mini }
                }
            }

            await MainActor.run {
                for (k, v) in newMap {
                    teamSkills[k] = v
                    Self.globalTSCache[k] = v
                }
                skillsLoading = false
            }
        }
    }

    // MARK: - Compact Row UI

    private func smallTSBadge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.92))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .clearCard(cornerRadius: 999)
    }

    private func teamRow(teamNum: String) -> some View {
        let team = event_teams_map[teamNum] ?? Team()
        let skill = teamSkills[teamNum]

        let tsText: String = {
            if let skill {
                return displayRoundedTenths(number: skill.trueskill)
            } else {
                return "…"
            }
        }()

        return NavigationLink(
            destination:
                EventTeamView(
                    teams_map: $teams_map,
                    event: event,
                    teamNumber: teamNum,
                    division: division
                )
                .environmentObject(settings)
                .environmentObject(dataController)
        ) {
            VStack(alignment: .leading, spacing: 6) {

                // TOP LINE (Team + TS inline)
                HStack(alignment: .center, spacing: 10) {

                    Text(team.number.isEmpty ? teamNum : team.number)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    smallTSBadge("TS \(tsText)") // ✅ TrueSkill next to name

                    Spacer()

                    if sortMode == .trueskill {
                        let rank = skill?.tsRank ?? Int.max
                        Text(rank == Int.max ? "—" : "#\(rank)")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundColor(.white.opacity(0.85))
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white.opacity(0.70))
                }

                // SECOND LINE (Team name)
                if !team.name.isEmpty {
                    Text(team.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.82))
                        .lineLimit(1)
                }

                // THIRD LINE (Location) smaller
                let loc = generateLocation(team)
                if !loc.isEmpty {
                    Text(loc)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10) // ✅ smaller height
            .clearCard(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            EventTeamsParallaxBackground()

            VStack(spacing: 10) {

                Spacer().frame(height: 70)

                // Top Controls (transparent)
                VStack(spacing: 10) {

                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.white.opacity(0.75))

                        TextField("Search team…", text: $teamNumberQuery)
                            .foregroundColor(.white)
                            .textInputAutocapitalization(.characters)
                            .disableAutocorrection(true)

                        if !teamNumberQuery.isEmpty {
                            Button { teamNumberQuery = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white.opacity(0.65))
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .clearCard(cornerRadius: 16)

                    // Sort mode
                    HStack(spacing: 8) {
                        Picker("Sort", selection: $sortMode) {
                            ForEach(EventTeamsSortMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(8)
                    }
                    .clearCard(cornerRadius: 16)

                    // status line
                    HStack {
                        Text(sortMode == .trueskill
                             ? (skillsLoading ? "Loading TrueSkill…" : "Sorted by TrueSkill")
                             : "Sorted A–Z")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.68))

                        Spacer()

                        Text("\(searchResults.count) teams")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.78))
                    }
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal)

                if showLoading {
                    Spacer().frame(height: 18)
                    ProgressView().tint(.white)
                    Spacer()

                } else if searchResults.isEmpty {
                    Spacer().frame(height: 18)
                    Text("No teams found")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))
                    Spacer()

                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 10) { // ✅ tighter spacing
                            ForEach(searchResults, id: \.self) { teamNum in
                                teamRow(teamNum: teamNum)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 6)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .onAppear {
            // build map
            event_teams_map.removeAll()
            for team in event_teams {
                event_teams_map[team.number] = team
            }

            fetch_event_teams_list()
        }
        .onChange(of: event_teams_list) { _ in
            // ✅ fast TS after teams are known
            loadTrueSkillFAST()
        }
        .onChange(of: sortMode) { mode in
            if mode == .trueskill {
                loadTrueSkillFAST()
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(pageTitle)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundColor(settings.topBarContentColor())

                    if sortMode == .trueskill {
                        Text("Ranked by TrueSkill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(settings.topBarContentColor().opacity(0.75))
                    }
                }
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(
                    destination: DataExporter(event: event)
                        .environmentObject(settings)
                ) {
                    Image(systemName: "doc.badge.plus")
                        .foregroundColor(settings.topBarContentColor())
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

// MARK: - Preview

struct EventTeams_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            EventTeams(
                event: Event(),
                teams_map: .constant([:]),
                event_teams: .constant([]),
                event_teams_list: []
            )
        }
    }
}
