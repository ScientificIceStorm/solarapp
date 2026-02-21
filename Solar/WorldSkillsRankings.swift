
import SwiftUI

// MARK: - WorldSkillsTeam model (same as before)

struct WorldSkillsTeam: Identifiable, Hashable {
    let id = UUID()
    let number: String
    let ranking: Int
    let additional_ranking: Int
    let driver: Int
    let programming: Int
    let highest_driver: Int
    let highest_programming: Int
    let combined: Int

    init(world_skills: WorldSkills, ranking: Int, additional_ranking: Int? = nil) {
        self.number = world_skills.team.number
        self.ranking = ranking
        self.additional_ranking = additional_ranking ?? 0
        self.driver = world_skills.driver
        self.programming = world_skills.programming
        self.highest_driver = world_skills.highest_driver
        self.highest_programming = world_skills.highest_programming
        self.combined = world_skills.combined
    }
}

// MARK: - Data Provider (same logic, no UI)

final class WorldSkillsTeams: ObservableObject {

    var world_skills_teams: [WorldSkillsTeam]

    init(region: Int = 0, letter: Character = "0", filter_array: [String] = [], fetch: Bool = false) {
        if fetch && API.world_skills_cache.teams.count == 0 {
            API.update_world_skills_cache()
        }

        self.world_skills_teams = []

        // Favorites
        if !filter_array.isEmpty {
            var rank = 1
            for team in API.world_skills_cache.teams {
                if !filter_array.contains(team.team.number) { continue }
                self.world_skills_teams.append(
                    WorldSkillsTeam(world_skills: team, ranking: rank, additional_ranking: team.ranking)
                )
                rank += 1
            }
        }
        // Region
        else if region != 0 {
            var rank = 1
            for team in API.world_skills_cache.teams {
                if region != team.event_region_id { continue }
                self.world_skills_teams.append(
                    WorldSkillsTeam(world_skills: team, ranking: rank, additional_ranking: team.ranking)
                )
                rank += 1
            }
        }
        // Letter
        else if letter != "0" {
            var rank = 1
            for team in API.world_skills_cache.teams {
                if letter != team.team.number.last { continue }
                self.world_skills_teams.append(
                    WorldSkillsTeam(world_skills: team, ranking: rank, additional_ranking: team.ranking)
                )
                rank += 1
            }
        }
        // World
        else {
            if API.world_skills_cache.teams.isEmpty { return }
            for i in 0..<API.world_skills_cache.teams.count {
                let team = API.world_skills_cache.teams[i]
                self.world_skills_teams.append(WorldSkillsTeam(world_skills: team, ranking: team.ranking))
            }
        }
    }
}

// MARK: - UI Helpers (file-local to avoid redeclare errors)

fileprivate extension View {
    func wsGlassCard(cornerRadius: CGFloat = 22) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}

fileprivate struct WSMountainsBackground: View {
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

fileprivate struct WSBigRankGhost: View {
    let rankText: String
    var body: some View {
        Text(rankText)
            .font(.system(size: 64, weight: .thin, design: .rounded))
            .foregroundColor(.white.opacity(0.18))
            .lineLimit(1)
            .minimumScaleFactor(0.2)
    }
}

fileprivate struct WSFilterButton: View {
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
            .wsGlassCard(cornerRadius: 18)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.30) : Color.clear, lineWidth: 1.2)
            )
        }
    }
}

// MARK: - Row Card (UPDATED)

fileprivate struct WorldSkillsCardRow: View {
    let team: WorldSkillsTeam

    private func rankString() -> String {
        if team.additional_ranking == 0 {
            return "#\(team.ranking)"
        }
        return "#\(team.ranking) (#\(team.additional_ranking))"
    }

    var body: some View {
        HStack(spacing: 10) {

            // Smaller ghost rank
            Text("#\(team.ranking)")
                .font(.system(size: 34, weight: .thin, design: .rounded))
                .foregroundColor(.white.opacity(0.18))
                .frame(width: 54, alignment: .leading)

            VStack(alignment: .leading, spacing: 6) {

                HStack {
                    Text(team.number)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)

                    Spacer()

                    Text("\(team.combined)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }

                // One compact stats row
                HStack(spacing: 14) {

                    Label("\(team.driver)", systemImage: "gamecontroller.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))

                    Label("\(team.programming)", systemImage: "chevron.left.slash.chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))

                    Spacer()

                    Text("Best D \(team.highest_driver)")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))

                    Text("Best A \(team.highest_programming)")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))
                }
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .wsGlassCard(cornerRadius: 18)
    }
}// MARK: - Main View

struct WorldSkillsRankings: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager

    @State private var displayTitle = "World Skills"

    // Filtering state
    @State private var region_id: Int = 0
    @State private var letter: Character = "0"
    @State private var mode: WSMode = .world

    // Data
    @State private var world_skills_rankings = WorldSkillsTeams(fetch: false)

    // Search
    @State private var searchText: String = ""

    // Import state
    @State private var importing = true
    @State private var show_leaderboard = false

    enum WSMode: String, CaseIterable {
        case world
        case favorites
        case region
        case letter
    }

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // Computed: filtered teams by search
    private var filteredTeams: [WorldSkillsTeam] {
        let base = world_skills_rankings.world_skills_teams

        let q = searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        if q.isEmpty { return base }

        return base.filter { team in
            team.number.uppercased().contains(q)
        }
    }

    // MARK: - Reload

    private func reloadWorld() {
        displayTitle = "World Skills"
        navigation_bar_manager.title = displayTitle
        region_id = 0
        letter = "0"
        mode = .world
        world_skills_rankings = WorldSkillsTeams(fetch: false)
    }

    private func reloadFavorites() {
        displayTitle = "Favorites Skills"
        navigation_bar_manager.title = displayTitle
        region_id = 0
        letter = "0"
        mode = .favorites
        world_skills_rankings = WorldSkillsTeams(filter_array: favorites.teams_as_array(), fetch: false)
    }

    private func reloadRegion(_ id: Int, name: String) {
        displayTitle = "\(name) Skills"
        navigation_bar_manager.title = displayTitle
        region_id = id
        letter = "0"
        mode = .region
        world_skills_rankings = WorldSkillsTeams(region: id, fetch: false)
    }

    private func reloadLetter(_ char: Character) {
        displayTitle = "\(char) Skills"
        navigation_bar_manager.title = displayTitle
        region_id = 0
        letter = char
        mode = .letter
        world_skills_rankings = WorldSkillsTeams(letter: char, fetch: false)
    }

    // MARK: - UI

    var body: some View {
        ZStack {

            WSMountainsBackground()
                .allowsHitTesting(false)
            if importing && API.world_skills_cache.teams.isEmpty {
                ImportingData()
                    .onReceive(timer) { _ in
                        if API.imported_skills {
                            world_skills_rankings = WorldSkillsTeams(fetch: false)
                            importing = false
                            show_leaderboard = true
                        }
                    }
            } else if !importing && API.world_skills_cache.teams.isEmpty {
                NoData()
            } else {

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {

                        Spacer().frame(height: 20)

                        // Filter bar
                        VStack(alignment: .leading, spacing: 12) {

                            Text("Filter")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.90))
                                .padding(.horizontal)

                            HStack(spacing: 10) {
                                WSFilterButton(
                                    title: "World",
                                    systemImage: "globe",
                                    isSelected: mode == .world
                                ) {
                                    reloadWorld()
                                }

                                WSFilterButton(
                                    title: "Favorites",
                                    systemImage: "star.fill",
                                    isSelected: mode == .favorites
                                ) {
                                    reloadFavorites()
                                }
                            }
                            .padding(.horizontal)

                            // Region + Letter
                            HStack(spacing: 10) {
                                Menu {
                                    Button("World") { reloadWorld() }

                                    ForEach(API.regions_map.sorted(by: <), id: \.key) { regionName, id in
                                        Button(regionName) {
                                            reloadRegion(id, name: regionName)
                                        }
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
                                    .wsGlassCard(cornerRadius: 18)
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
                                    .wsGlassCard(cornerRadius: 18)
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
                                .wsGlassCard(cornerRadius: 18)
                            }
                            .padding(.horizontal)
                        }
                        .padding(.top, 6)

                        // Leaderboard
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
                                        WorldSkillsCardRow(team: team)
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

            if API.world_skills_cache.teams.isEmpty && API.imported_skills {
                world_skills_rankings = WorldSkillsTeams(fetch: false)
                importing = false
            } else if !API.world_skills_cache.teams.isEmpty {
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

struct WorldSkillsRankings_Previews: PreviewProvider {
    static var previews: some View {
        WorldSkillsRankings()
    }
}
