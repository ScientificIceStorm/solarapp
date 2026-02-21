
import SwiftUI
import UniformTypeIdentifiers

// MARK: - TrueSkillTeam model (same data, new UI)

struct TrueSkillTeam: Identifiable, Hashable {
    let id = UUID()
    let number: String
    let trueskill: Double
    let abs_ranking: Int
    let ranking: Int
    let ranking_change: Int
    let ccwm: Double
    let total_wins: Int
    let total_losses: Int
    let total_ties: Int
    let favorite_view: Bool
}

// MARK: - Data Provider (same logic)

final class TrueSkillTeams: ObservableObject {

    var trueskill_teams: [TrueSkillTeam]

    init(region: String = "", letter: Character = "0", filter_array: [String] = [], fetch: Bool = false) {
        if fetch {
            API.update_vrc_data_analysis_cache()
        }

        self.trueskill_teams = []

        // Favorites
        if !filter_array.isEmpty {
            var rank = 1
            for team in API.vrc_data_analysis_cache.teams {
                if !filter_array.contains(team.team_number) { continue }
                self.trueskill_teams.append(
                    TrueSkillTeam(
                        number: team.team_number,
                        trueskill: team.trueskill,
                        abs_ranking: rank,
                        ranking: team.ts_ranking,
                        ranking_change: team.ranking_change,
                        ccwm: team.ccwm ?? 0,
                        total_wins: team.total_wins,
                        total_losses: team.total_losses,
                        total_ties: team.total_ties,
                        favorite_view: true
                    )
                )
                rank += 1
            }
        }
        // Region
        else if !region.isEmpty {
            var rank = 1
            for team in API.vrc_data_analysis_cache.teams {
                if region != team.loc_region { continue }
                self.trueskill_teams.append(
                    TrueSkillTeam(
                        number: team.team_number,
                        trueskill: team.trueskill,
                        abs_ranking: rank,
                        ranking: team.ts_ranking,
                        ranking_change: team.ranking_change,
                        ccwm: team.ccwm ?? 0,
                        total_wins: team.total_wins,
                        total_losses: team.total_losses,
                        total_ties: team.total_ties,
                        favorite_view: false
                    )
                )
                rank += 1
            }
        }
        // Letter
        else if letter != "0" {
            var rank = 1
            for team in API.vrc_data_analysis_cache.teams {
                if letter != team.team_number.last { continue }
                self.trueskill_teams.append(
                    TrueSkillTeam(
                        number: team.team_number,
                        trueskill: team.trueskill,
                        abs_ranking: rank,
                        ranking: team.ts_ranking,
                        ranking_change: team.ranking_change,
                        ccwm: team.ccwm ?? 0,
                        total_wins: team.total_wins,
                        total_losses: team.total_losses,
                        total_ties: team.total_ties,
                        favorite_view: false
                    )
                )
                rank += 1
            }
        }
        // World
        else {
            if API.vrc_data_analysis_cache.teams.isEmpty { return }
            for i in 0..<API.vrc_data_analysis_cache.teams.count {
                let team = API.vrc_data_analysis_cache.teams[i]
                self.trueskill_teams.append(
                    TrueSkillTeam(
                        number: team.team_number,
                        trueskill: team.trueskill,
                        abs_ranking: i + 1,
                        ranking: team.ts_ranking,
                        ranking_change: team.ranking_change,
                        ccwm: team.ccwm ?? 0,
                        total_wins: team.total_wins,
                        total_losses: team.total_losses,
                        total_ties: team.total_ties,
                        favorite_view: false
                    )
                )
            }
        }
    }
}

// MARK: - UI Helpers (file-local to avoid redeclare errors)

fileprivate extension View {
    func tsGlassCard(cornerRadius: CGFloat = 22) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.08)) // ✅ more transparent / blends into bg
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}


fileprivate struct TSMountainsBackground: View {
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

fileprivate struct TSBigRankGhost: View {
    let rankText: String
    var body: some View {
        Text(rankText)
            .font(.system(size: 64, weight: .thin, design: .rounded))
            .foregroundColor(.white.opacity(0.18))
            .lineLimit(1)
            .minimumScaleFactor(0.2)
    }
}

fileprivate struct TSStatPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.70))
            Text(value)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .tsGlassCard(cornerRadius: 16)
    }
}

fileprivate struct TSFilterButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .tsGlassCard(cornerRadius: 18)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.30) : Color.clear, lineWidth: 1.2)
            )
        }
    }
}

fileprivate struct TSRankChangeChip: View {
    let delta: Int

    private var arrow: String {
        if delta > 0 { return "arrow.up" }
        if delta < 0 { return "arrow.down" }
        return "minus"
    }

    private var label: String {
        if delta == 0 { return "0" }
        return "\(abs(delta))"
    }

    private var tint: Color {
        if delta > 0 { return .green.opacity(0.85) }
        if delta < 0 { return .red.opacity(0.85) }
        return .white.opacity(0.70)
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: arrow)
                .font(.system(size: 12, weight: .bold))
            Text(label)
                .font(.system(size: 12, weight: .bold))
        }
        .foregroundColor(tint)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: - Row Card (new)

fileprivate struct TrueSkillCardRow: View {
    let team: TrueSkillTeam

    private func wltString() -> String {
        let total = team.total_wins + team.total_losses + team.total_ties
        if total <= 0 { return "—" }
        return "\(team.total_wins)-\(team.total_losses)-\(team.total_ties)"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {

            // Huge ghost rank
            TSBigRankGhost(rankText: "#\(team.abs_ranking)")
                .frame(width: 92, alignment: .leading)

            VStack(alignment: .leading, spacing: 10) {

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(team.number)
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)

                        HStack(spacing: 8) {
                            Text("#\(team.abs_ranking)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.white.opacity(0.70))

                            if team.ranking_change != 0 {
                                TSRankChangeChip(delta: team.ranking_change)
                            }
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(displayRoundedTenths(number: team.trueskill))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("TrueSkill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.70))
                    }
                }

                HStack(spacing: 10) {
                    TSStatPill(title: "CCWM", value: displayRoundedTenths(number: team.ccwm))
                    TSStatPill(title: "W-L-T", value: wltString())
                    TSStatPill(title: "TS Rank", value: "#\(team.ranking)")
                }
            }
        }
        .padding(16)
        .tsGlassCard(cornerRadius: 24)
    }
}

// MARK: - Main View

struct TrueSkillRankings: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager

    @State private var displayTitle = "World TrueSkill"

    enum TSMode: String {
        case world
        case favorites
        case region
        case letter
    }

    @State private var mode: TSMode = .world
    @State private var region: String = ""
    @State private var letter: Character = "0"

    @State private var trueskill_rankings = TrueSkillTeams(fetch: false)

    // search
    @State private var searchText: String = ""

    // importing
    @State private var importing = true
    @State private var show_leaderboard = false

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // filtered list
    private var filteredTeams: [TrueSkillTeam] {
        let base = trueskill_rankings.trueskill_teams

        let q = searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        if q.isEmpty { return base }

        return base.filter { team in
            team.number.uppercased().contains(q)
        }
    }

    // MARK: - Reload helpers

    private func reloadWorld() {
        displayTitle = "World TrueSkill"
        navigation_bar_manager.title = displayTitle
        mode = .world
        region = ""
        letter = "0"
        trueskill_rankings = TrueSkillTeams(fetch: false)
    }

    private func reloadFavorites() {
        displayTitle = "Favorites TrueSkill"
        navigation_bar_manager.title = displayTitle
        mode = .favorites
        region = ""
        letter = "0"
        trueskill_rankings = TrueSkillTeams(filter_array: favorites.teams_as_array(), fetch: false)
    }

    private func reloadRegion(_ regionStr: String) {
        displayTitle = "\(regionStr) TrueSkill"
        navigation_bar_manager.title = displayTitle
        mode = .region
        region = regionStr
        letter = "0"
        trueskill_rankings = TrueSkillTeams(region: regionStr, fetch: false)
    }

    private func reloadLetter(_ char: Character) {
        displayTitle = "\(char) TrueSkill"
        navigation_bar_manager.title = displayTitle
        mode = .letter
        region = ""
        letter = char
        trueskill_rankings = TrueSkillTeams(letter: char, fetch: false)
    }

    var body: some View {
        ZStack {

            TSMountainsBackground()
                .allowsHitTesting(false)
            if importing && API.vrc_data_analysis_cache.teams.isEmpty {
                ImportingData()
                    .onReceive(timer) { _ in
                        if API.imported_trueskill {
                            trueskill_rankings = TrueSkillTeams(fetch: false)
                            importing = false
                            show_leaderboard = true
                        }
                    }
            } else if !importing && API.vrc_data_analysis_cache.teams.isEmpty {
                NoData()
            } else {

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {

                        Spacer().frame(height: 20)

                        // Big filter bar
                        VStack(alignment: .leading, spacing: 12) {

                            Text("Filter")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.90))
                                .padding(.horizontal)

                            HStack(spacing: 10) {
                                TSFilterButton(
                                    title: "World",
                                    systemImage: "globe",
                                    isSelected: mode == .world
                                ) {
                                    reloadWorld()
                                }

                                TSFilterButton(
                                    title: "Favorites",
                                    systemImage: "star.fill",
                                    isSelected: mode == .favorites
                                ) {
                                    reloadFavorites()
                                }
                            }
                            .padding(.horizontal)

                            // Region + Letter menus (still menus but way nicer)
                            HStack(spacing: 10) {

                                Menu {
                                    Button("World") { reloadWorld() }
                                    ForEach(API.vrc_data_analysis_regions_map.sorted(by: <)) { regionStr in
                                        Button(regionStr) { reloadRegion(regionStr) }
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "map")
                                        Text("Region")
                                            .font(.system(size: 14, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 12, weight: .semibold))
                                            .opacity(0.85)
                                    }
                                    .foregroundColor(.white)
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 14)
                                    .tsGlassCard(cornerRadius: 18)
                                }

                                Menu {
                                    ForEach(["A","B","C","D","E","F","G","H","J","K","L","M","N","P","Q","R","S","T","U","V","W","X","Y","Z"], id: \.self) { s in
                                        Button(s) { reloadLetter(s.first!) }
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "textformat")
                                        Text("Letter")
                                            .font(.system(size: 14, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 12, weight: .semibold))
                                            .opacity(0.85)
                                    }
                                    .foregroundColor(.white)
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 14)
                                    .tsGlassCard(cornerRadius: 18)
                                }
                            }
                            .padding(.horizontal)

                            // Search
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Search your team")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white.opacity(0.85))

                                HStack(spacing: 10) {
                                    Image(systemName: "magnifyingglass")
                                        .foregroundColor(.white.opacity(0.85))

                                    TextField("Example: 98601Y", text: $searchText)
                                        .textInputAutocapitalization(.characters)
                                        .autocorrectionDisabled(true)
                                        .foregroundColor(.white)

                                    if !searchText.isEmpty {
                                        Button {
                                            searchText = ""
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.white.opacity(0.85))
                                        }
                                    }
                                }
                                .padding(14)
                                .tsGlassCard(cornerRadius: 18)
                            }
                            .padding(.horizontal)
                        }
                        .padding(.top, 6)

                        // leaderboard
                        VStack(alignment: .leading, spacing: 12) {

                            Text(displayTitle)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal)

                            if filteredTeams.isEmpty {
                                Text("No teams found.")
                                    .foregroundColor(.white.opacity(0.75))
                                    .font(.system(size: 14, weight: .semibold))
                                    .padding(.horizontal)
                            } else {
                                LazyVStack(spacing: 12) {
                                    ForEach(filteredTeams, id: \.self) { team in
                                        TrueSkillCardRow(team: team)
                                            .padding(.horizontal)
                                    }
                                }
                            }
                        }

                        Spacer().frame(height: 30)
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            show_leaderboard = true
            navigation_bar_manager.title = displayTitle

            if API.vrc_data_analysis_cache.teams.isEmpty && API.imported_trueskill {
                trueskill_rankings = TrueSkillTeams(fetch: false)
                importing = false
            } else if !API.vrc_data_analysis_cache.teams.isEmpty {
                importing = false
            } else {
                importing = true
            }
        }
        .onDisappear {
            show_leaderboard = false
        }
    }
}

// MARK: - Preview

struct TrueSkillRankings_Previews: PreviewProvider {
    static var previews: some View {
        TrueSkillRankings()
    }
}
