
import SwiftUI
import OrderedCollections

// MARK: - Shared Glass + Background

fileprivate extension View {
    func clearCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(Color.clear) // ✅ 100% transparent
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
    }
}


struct LookupParallaxBackground: View {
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

// MARK: - Root Lookup Page

struct Lookup: View {

    @Binding var lookup_type: Int

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager

    var body: some View {
        ZStack {
            LookupParallaxBackground()

            VStack(spacing: 14) {

                Spacer().frame(height: 70)

                // segmented picker
                HStack(spacing: 8) {
                    Picker("Lookup", selection: $lookup_type) {
                        Text("Teams").tag(0)
                        Text("Events").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(10)
                }
                .padding(.horizontal)
                .clearCard(cornerRadius: 22)
                .padding(.horizontal)

                if lookup_type == 0 {
                    TeamLookup()
                        .environmentObject(wcSession)
                        .environmentObject(settings)
                        .environmentObject(favorites)
                        .environmentObject(dataController)
                } else {
                    EventLookup()
                        .environmentObject(wcSession)
                        .environmentObject(settings)
                        .environmentObject(favorites)
                        .environmentObject(dataController)
                }

                Spacer(minLength: 0)
            }
        }
        .onAppear { navigation_bar_manager.title = "Lookup" }
        .tint(settings.buttonColor())
    }
}

//////////////////////////////////////////////////////////////
// MARK: - EVENT LOOKUP (LIVE SEARCH + DEFAULT FEED)
//////////////////////////////////////////////////////////////

class EventSearch: ObservableObject {
    @Published var event_indexes: [String]
    @Published var events: [Event]

    init(
        name_query: String? = nil,
        season_query: Int? = nil,
        level_query: Int? = nil,
        grade_query: Int? = nil,
        region_query: Int? = nil,
        no_leagues: Bool = false,
        page: Int = 1
    ) {
        event_indexes = []
        events = []

        if name_query == nil { return }

        var scraper_params = [String: Any]()

        if let name_query, !name_query.isEmpty { scraper_params["name"] = name_query }
        if let season_query { scraper_params["seasonId"] = season_query }

        if no_leagues || name_query == nil || name_query == "" { scraper_params["eventType"] = 1 }
        if level_query != 0 { scraper_params["level_class_id"] = level_query }
        if grade_query != 0 { scraper_params["grade_level_id"] = grade_query }
        if region_query != 0 { scraper_params["event_region"] = region_query }

        scraper_params["page"] = page

        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy"

        scraper_params["from_date"] =
            API.active_season_id() == season_query &&
            (name_query == nil || name_query!.isEmpty)
            ? formatter.string(from: Date())
            : "01-Jan-1970"

        let sku_array = SolarAPI.robotevents_competition_scraper(params: scraper_params)

        let data = SolarAPI.robotevents_request(
            request_url: "/seasons/\(season_query ?? API.selected_season_id())/events",
            params: ["sku": sku_array]
        )

        for event_data in data {
            events.append(Event(fetch: false, data: event_data))
        }

        for i in 0..<events.count {
            event_indexes.append(String(i))
        }
    }
}

struct EventLookup: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController

    @State private var events: EventSearch = EventSearch()

    @State private var name_query: String = ""
    @State private var season_query: Int = API.selected_season_id()
    @State private var level_query: Int = 0
    @State private var grade_query: Int = 0
    @State private var region_query: Int = 0
    @State private var page: Int = 1

    @State private var showLoading = false
    @State private var loaded = false

    @State private var showFiltersSheet = false
    @State private var debounceWorkItem: DispatchWorkItem?

    private func event_query(
        name_query: String,
        season_query: Int,
        level_query: Int,
        grade_query: Int,
        region_query: Int,
        no_leagues: Bool = false,
        page: Int = 1
    ) {
        showLoading = true
        DispatchQueue.global(qos: .userInteractive).async {
            let fetched = EventSearch(
                name_query: name_query,
                season_query: season_query,
                level_query: level_query,
                grade_query: grade_query,
                region_query: region_query,
                no_leagues: no_leagues,
                page: page
            )
            DispatchQueue.main.async {
                self.events = fetched
                self.showLoading = false
            }
        }
    }

    private func kickOffSearchDebounced() {
        debounceWorkItem?.cancel()

        let item = DispatchWorkItem {
            self.page = 1
            self.event_query(
                name_query: self.name_query,
                season_query: self.season_query,
                level_query: self.level_query,
                grade_query: self.grade_query,
                region_query: self.region_query,
                no_leagues: true,
                page: 1
            )
        }

        debounceWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    private func clearFilters() {
        season_query = API.selected_season_id()
        grade_query = 0
        level_query = 0
        region_query = 0
        page = 1

        event_query(
            name_query: name_query,
            season_query: season_query,
            level_query: level_query,
            grade_query: grade_query,
            region_query: region_query,
            no_leagues: true,
            page: 1
        )
    }

    var body: some View {
        VStack(spacing: 14) {

            // Search header card
            VStack(spacing: 12) {

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.white.opacity(0.8))

                    TextField("Search events…", text: $name_query)
                        .foregroundColor(.white)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled(true)
                        .submitLabel(.search)
                        .onSubmit {
                            page = 1
                            event_query(
                                name_query: name_query,
                                season_query: season_query,
                                level_query: level_query,
                                grade_query: grade_query,
                                region_query: region_query,
                                no_leagues: true,
                                page: 1
                            )
                        }
                        .onChange(of: name_query) { _ in
                            kickOffSearchDebounced()
                        }

                    Button {
                        showFiltersSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(10)
                            .clearCard(cornerRadius: 14)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .clearCard(cornerRadius: 22)

                // filter summary line
                HStack(spacing: 8) {
                    Text("Season \(season_query)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))

                    if level_query != 0 {
                        Text("• Level \(level_query)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }

                    if grade_query != 0 {
                        Text("• Grade \(grade_query)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }

                    if region_query != 0 {
                        Text("• Region \(region_query)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }

                    Spacer()

                    if level_query != 0 || grade_query != 0 || region_query != 0 || season_query != API.selected_season_id() {
                        Button("Clear") { clearFilters() }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.horizontal)

            if showLoading {
                ProgressView().tint(.white)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {

                    if events.events.isEmpty && !showLoading {
                        Text(name_query.isEmpty ? "No upcoming/recent events found" : "No events found")
                            .foregroundColor(.white.opacity(0.7))
                            .font(.system(size: 14, weight: .semibold))
                            .padding(.top, 8)
                    } else {
                        ForEach(events.event_indexes, id: \.self) { idx in
                            let ev = events.events[Int(idx) ?? 0]
                            EventGlassCard(event: ev)
                                .environmentObject(wcSession)
                                .environmentObject(settings)
                                .environmentObject(dataController)
                        }
                    }

                    // paging
                    if !(name_query.isEmpty) {
                        HStack(spacing: 14) {
                            Button {
                                guard page > 1 else { return }
                                showLoading = true
                                events = EventSearch()
                                page -= 1
                                event_query(
                                    name_query: name_query,
                                    season_query: season_query,
                                    level_query: level_query,
                                    grade_query: grade_query,
                                    region_query: region_query,
                                    no_leagues: true,
                                    page: page
                                )
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 46, height: 46)
                                    .clearCard(cornerRadius: 16)
                            }
                            .disabled(page <= 1 || showLoading)

                            Text("Page \(page)")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))

                            Button {
                                showLoading = true
                                events = EventSearch()
                                page += 1
                                event_query(
                                    name_query: name_query,
                                    season_query: season_query,
                                    level_query: level_query,
                                    grade_query: grade_query,
                                    region_query: region_query,
                                    no_leagues: true,
                                    page: page
                                )
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 46, height: 46)
                                    .clearCard(cornerRadius: 16)
                            }
                            .disabled(events.events.count < 20 || showLoading)
                        }
                        .padding(.top, 8)
                        .padding(.bottom, 30)
                    } else {
                        Spacer().frame(height: 30)
                    }
                }
                .padding(.horizontal)
            }
        }
        .onAppear {
            if !loaded {
                season_query = UserSettings.getSelectedSeasonID()

                event_query(
                    name_query: "",
                    season_query: season_query,
                    level_query: level_query,
                    grade_query: grade_query,
                    region_query: region_query,
                    no_leagues: true,
                    page: 1
                )
                loaded = true
            }
        }
        .sheet(isPresented: $showFiltersSheet) {
            EventFiltersSheet(
                season_query: $season_query,
                level_query: $level_query,
                grade_query: $grade_query,
                region_query: $region_query,
                onApply: {
                    page = 1
                    event_query(
                        name_query: name_query,
                        season_query: season_query,
                        level_query: level_query,
                        grade_query: grade_query,
                        region_query: region_query,
                        no_leagues: true,
                        page: 1
                    )
                }
            )
            .presentationDetents([.medium, .large])
        }
        .tint(settings.buttonColor())
    }
}

// MARK: - Event Card

struct EventGlassCard: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let event: Event

    private func locationString() -> String {
        [event.city, event.region, event.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
            .replacingOccurrences(of: "United States", with: "USA")
    }

    var body: some View {

        NavigationLink {
            EventView(event: event)
                .environmentObject(wcSession)
                .environmentObject(settings)
                .environmentObject(dataController)
        } label: {

            ZStack(alignment: .bottomLeading) {

                // Banner (ONLY if available)
                EventBannerView(event: event, height: 160, cornerRadius: 26)

                // Overlay Text
                VStack(alignment: .leading, spacing: 6) {

                    Text(event.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)

                    Text(locationString())
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))

                    if let start = event.start, let end = event.end {
                        Text("\(start.formatted(date: .abbreviated, time: .omitted)) → \(end.formatted(date: .abbreviated, time: .omitted))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding(18)
            }
        }
        .buttonStyle(.plain)
    }
}// MARK: - Filters Sheet

struct EventFiltersSheet: View {

    @Binding var season_query: Int
    @Binding var level_query: Int
    @Binding var grade_query: Int
    @Binding var region_query: Int

    let onApply: () -> Void

    @Environment(\.dismiss) private var dismiss

    private func format_season_option(raw: String) -> String {
        var season = raw
        season = season
            .replacingOccurrences(of: "VRC ", with: "")
            .replacingOccurrences(of: "V5RC ", with: "")
            .replacingOccurrences(of: "VEXU ", with: "")
            .replacingOccurrences(of: "VURC ", with: "")
        let split = season.split(separator: "-")
        if split.count == 1 { return season }
        return "\(split[0])-\(split[1].dropFirst(2))"
    }

    var body: some View {
        NavigationStack {
            Form {

                Section("Season") {
                    let idx = (UserSettings.getGradeLevel() != "College") ? 0 : 1
                    Picker("Season", selection: $season_query) {
                        ForEach(API.season_id_map[idx].keys.sorted().reversed(), id: \.self) { sid in
                            Text(format_season_option(raw: API.season_id_map[idx][sid] ?? "Unknown"))
                                .tag(sid)
                        }
                    }
                }

                Section("Level") {
                    let idx = (UserSettings.getGradeLevel() != "College") ? 0 : 1
                    Picker("Level", selection: $level_query) {
                        ForEach(0..<8, id: \.self) { id in
                            Text(API.level_map[idx][id] ?? "Unknown")
                                .tag(id)
                        }
                    }
                }

                Section("Grade") {
                    let idx = (UserSettings.getGradeLevel() != "College") ? 0 : 1
                    Picker("Grade", selection: $grade_query) {
                        ForEach(0..<3, id: \.self) { id in
                            Text(API.grade_map[idx][id] ?? "Unknown")
                                .tag(id)
                        }
                    }
                }

                Section("Region") {
                    Picker("Region", selection: $region_query) {
                        Text("All").tag(0)
                        ForEach(API.regions_map.sorted(by: <), id: \.key) { region, id in
                            Text(region).tag(id)
                        }
                    }
                }

                Section {
                    Button("Apply Filters") {
                        onApply()
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .bold))

                    Button("Reset Filters") {
                        season_query = API.selected_season_id()
                        level_query = 0
                        grade_query = 0
                        region_query = 0
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

//////////////////////////////////////////////////////////////
// MARK: - TEAM LOOKUP (GLASS + HERO UI)
//////////////////////////////////////////////////////////////

struct TeamLookup: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController

    @State var team_number: String
    @State var favorited: Bool = false
    @State var fetch: Bool
    @State var fetched: Bool = false

    @State private var team: Team = Team()
    @State private var vrc_data_analysis = VRCDataAnalysis()
    @State private var world_skills = WorldSkills(team: Team(), data: [String: Any]())
    @State private var avg_rank: Double = 0.0

    @State private var award_counts = OrderedDictionary<String, Int>()
    @State private var showLoading: Bool = false
    @State private var editable: Bool

    init(team_number: String = "", editable: Bool = true, fetch: Bool = false) {
        self._team_number = State(initialValue: team_number)
        self._editable = State(initialValue: editable)
        self._fetch = State(initialValue: fetch)
    }

    private func fetch_info(number: String) {
        hideKeyboard()

        showLoading = true
        team_number = number.uppercased()

        DispatchQueue.global(qos: .userInteractive).async {

            let fetched_team = Team(number: number)

            if fetched_team.id == 0 {
                DispatchQueue.main.async { showLoading = false }
                return
            }

            let fetched_vrc = API.vrc_data_analysis_for(team: fetched_team, fetch_re_match_statistics: true)

            let fetched_ws = API.world_skills_for(team: fetched_team)
                ?? WorldSkills(team: fetched_team, data: [String: Any]())

            let fetched_avg = fetched_team.average_ranking()

            fetched_team.fetch_awards()
            fetched_team.awards.sort(by: { $0.order < $1.order })

            var counts = OrderedDictionary<String, Int>()
            for award in fetched_team.awards {
                counts[award.title] = (counts[award.title] ?? 0) + 1
            }

            let isFav = favorites.favorite_teams.contains(fetched_team.number)

            DispatchQueue.main.async {
                team = fetched_team
                vrc_data_analysis = fetched_vrc
                world_skills = fetched_ws
                avg_rank = fetched_avg
                award_counts = counts
                favorited = isFav
                showLoading = false
                fetched = true
            }
        }
    }

    private func safeRank(_ x: Int) -> String {
        x > 0 ? "#\(x)" : "—"
    }

    private func wlText() -> String {
        let total = vrc_data_analysis.total_wins + vrc_data_analysis.total_losses + vrc_data_analysis.total_ties
        if total <= 0 { return "—" }
        return "\(vrc_data_analysis.total_wins)-\(vrc_data_analysis.total_losses)-\(vrc_data_analysis.total_ties)"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {

                // Search row
                HStack(spacing: 10) {

                    if fetched {
                        Link(destination: URL(string: "https://www.robotevents.com/teams/VRC/\(team.number)")!) {
                            Image(systemName: "link")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 46, height: 46)
                                .clearCard(cornerRadius: 16)
                        }
                    }

                    TextField("98601Y", text: $team_number, onEditingChanged: { _ in
                        team = Team()
                        vrc_data_analysis = VRCDataAnalysis()
                        world_skills = WorldSkills(team: Team(), data: [String: Any]())
                        avg_rank = 0
                        fetched = false
                        favorited = false
                        showLoading = false
                    }, onCommit: {
                        fetch_info(number: team_number)
                    })
                    .disabled(!editable)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled(true)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 12)
                    .clearCard(cornerRadius: 18)
                    .onAppear {
                        if fetch {
                            fetch_info(number: team_number)
                            fetch = false
                        }
                    }

                    Button(action: {
                        if team_number.isEmpty { return }
                        hideKeyboard()

                        let q = team_number.uppercased()
                        if team.number != q {
                            fetch_info(number: q)
                            return
                        }

                        if favorites.favorite_teams.contains(team.number) {
                            favorites.favorite_teams.removeAll(where: { $0 == team.number })
                            favorited = false
                        } else {
                            favorites.favorite_teams.append(team.number)
                            favorited = true
                        }

                        favorites.sort_teams()
                        defaults.set(favorites.favorite_teams, forKey: "favorite_teams")
                        wcSession.updateFavorites()
                    }) {
                        Image(systemName: favorited ? "star.fill" : "star")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(favorited ? .yellow : .white)
                            .frame(width: 46, height: 46)
                            .clearCard(cornerRadius: 16)
                    }
                }
                .padding(.horizontal)

                if showLoading {
                    ProgressView().tint(.white)
                }

                if fetched {

                    TeamHeroGlassCard(team: team, vrc: vrc_data_analysis, ws: world_skills, avgRank: avg_rank)
                        .padding(.horizontal)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        InfoGlassCard(title: "Robot", value: team.robot_name, icon: "cube.transparent")
                        InfoGlassCard(title: "Organization", value: team.organization, icon: "building.2")

                        InfoGlassCard(
                            title: "TrueSkill",
                            value: safeRank(vrc_data_analysis.ts_ranking),
                            subtitle: vrc_data_analysis.ts_ranking > 0 ? "\(displayRoundedTenths(number: vrc_data_analysis.trueskill)) TS" : nil,
                            icon: "chart.line.uptrend.xyaxis"
                        )

                        InfoGlassCard(
                            title: "World Skills",
                            value: safeRank(world_skills.ranking),
                            subtitle: world_skills.ranking > 0 ? "\(world_skills.combined) pts" : nil,
                            icon: "globe"
                        )

                        InfoGlassCard(
                            title: "Skills Split",
                            value: (world_skills.combined > 0 ? "\(world_skills.combined)" : "—"),
                            subtitle: "Driver \(world_skills.driver) • Prog \(world_skills.programming)",
                            icon: "bolt.fill"
                        )

                        InfoGlassCard(
                            title: "Match Stats",
                            value: wlText(),
                            subtitle: "CCWM \(displayRoundedTenths(number: vrc_data_analysis.ccwm ?? 0))",
                            icon: "flag.checkered"
                        )
                    }
                    .padding(.horizontal)

                    // Awards breakdown
                    if !award_counts.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Awards")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal)

                            VStack(spacing: 8) {
                                ForEach(0..<award_counts.count, id: \.self) { i in
                                    let title = Array(award_counts.keys)[i]
                                    let count = Array(award_counts.values)[i]

                                    HStack(spacing: 10) {
                                        Text("\(count)x")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.white)
                                            .frame(width: 44, alignment: .leading)

                                        Text(title)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundColor(.white.opacity(0.88))

                                        Spacer()
                                    }
                                    .padding(.horizontal, 14)
                                }
                            }
                            .padding(.vertical, 12)
                            .clearCard(cornerRadius: 22)
                            .padding(.horizontal)
                        }
                        .padding(.top, 6)
                    }

                    // Actions
                    if editable && !team.number.isEmpty {

                        VStack(spacing: 12) {

                            NavigationLink(
                                destination: TeamPastPredictionsView(teamNumber: team.number)
                                    .environmentObject(settings)
                                    .environmentObject(dataController)
                            ) {
                                HStack(spacing: 10) {
                                    Image(systemName: "sparkles")
                                    Text("Past Event Predictions")
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(16)
                                .clearCard(cornerRadius: 22)
                            }

                            NavigationLink(
                                destination: TeamEventsView(team_number: team.number)
                                    .environmentObject(wcSession)
                                    .environmentObject(settings)
                                    .environmentObject(dataController)
                            ) {
                                HStack(spacing: 10) {
                                    Image(systemName: "calendar")
                                    Text("View All Events")
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(16)
                                .clearCard(cornerRadius: 22)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 6)
                    }

                    Spacer().frame(height: 28)

                } else {

                    VStack(spacing: 6) {
                        Text("Search a team")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)

                        Text("Example: 98601Y")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.top, 18)
                }
            }
            .padding(.bottom, 40)
        }
        .tint(settings.buttonColor())
    }
}

// MARK: - Glass Team Components

struct InfoGlassCard: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                }

                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.70))
                    .lineLimit(1)
            }

            Text(value.isEmpty ? "—" : value)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(2)

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.72))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 98, alignment: .topLeading)
        .clearCard(cornerRadius: 20)
    }
}

struct TeamHeroGlassCard: View {

    let team: Team
    let vrc: VRCDataAnalysis
    let ws: WorldSkills
    let avgRank: Double

    private func safeRank(_ x: Int) -> String { x > 0 ? "#\(x)" : "—" }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(team.number)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.white)

                    Text(team.name.isEmpty ? "Team" : team.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.78))
                        .lineLimit(1)

                    Text("\(team.city), \(team.region)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }

                Spacer()

                Text("TEAM")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundColor(.white.opacity(0.10))
                    .offset(y: -6)
            }

            HStack(spacing: 10) {
                StatPill(title: "TrueSkill", value: safeRank(vrc.ts_ranking))
                StatPill(title: "World Skills", value: safeRank(ws.ranking))
            }

            HStack(spacing: 10) {
                StatPill(
                    title: "W-L-T",
                    value: "\(vrc.total_wins)-\(vrc.total_losses)-\(vrc.total_ties)"
                )
                StatPill(
                    title: "CCWM • AvgQ",
                    value: "\(displayRoundedTenths(number: vrc.ccwm ?? 0)) • \(displayRoundedTenths(number: avgRank))"
                )
            }
        }
        .padding(16)
        .clearCard(cornerRadius: 26)
    }
}

struct StatPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.70))

            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .clearCard(cornerRadius: 18)
    }
}

//////////////////////////////////////////////////////////////
// MARK: - Past Event Predictions Page (TrueSkill-based)
//////////////////////////////////////////////////////////////

struct TeamPastPrediction: Identifiable {
    let id = UUID()

    let event: Event
    let teamNumber: String

    let teamTrueSkill: Double
    let teamRankInEventByTS: Int
    let totalTeams: Int

    let predictedWin: Bool
}

struct TeamPastPredictionsView: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let teamNumber: String

    @State private var loading = true
    @State private var predictions: [TeamPastPrediction] = []
    @State private var errorText: String? = nil

    private func fetchPastEvents(teamNumber: String) -> [Event] {
        let t = Team(number: teamNumber)
        if t.id == 0 { return [] }

        let data = SolarAPI.robotevents_request(
            request_url: "/teams/\(t.id)/events",
            params: [
                "season": API.selected_season_id(),
                "per_page": 250
            ]
        )

        var events: [Event] = []
        for d in data {
            events.append(Event(fetch: false, data: d))
        }

        let now = Date()
        let past = events.filter { ev in
            if let end = ev.end { return end < now }
            if let start = ev.start { return start < now }
            return false
        }

        return past.sorted { ($0.start ?? .distantPast) > ($1.start ?? .distantPast) }
    }

    private func fetchTS(teamNum: String) -> Double {
        let t = Team(number: teamNum, fetch: false)
        if t.id == 0 { return 0 }
        return API.vrc_data_analysis_for(team: t, fetch_re_match_statistics: false).trueskill
    }

    private func favored(rank: Int, total: Int) -> Bool {
        guard total > 0 else { return false }
        // top half => "favored" (easy + intuitive)
        return rank <= max(1, total / 2)
    }

    private func loadPredictions() {
        loading = true
        predictions.removeAll()
        errorText = nil

        DispatchQueue.global(qos: .userInteractive).async {

            let me = Team(number: teamNumber, fetch: false)
            if me.id == 0 {
                DispatchQueue.main.async {
                    self.loading = false
                    self.errorText = "Team not found."
                }
                return
            }

            let myTS = fetchTS(teamNum: teamNumber)
            let events = fetchPastEvents(teamNumber: teamNumber)

            if events.isEmpty {
                DispatchQueue.main.async {
                    self.loading = false
                    self.errorText = "No past events found."
                }
                return
            }

            var out: [TeamPastPrediction] = []

            for ev in events.prefix(25) {
                var evCopy = ev
                evCopy.fetch_info()

                let teamNums = evCopy.teams.map { $0.number }.filter { !$0.isEmpty }
                if teamNums.isEmpty { continue }

                var arr: [(String, Double)] = []
                arr.reserveCapacity(teamNums.count)

                for num in teamNums {
                    arr.append((num, fetchTS(teamNum: num)))
                }

                arr.sort { $0.1 > $1.1 }

                let total = arr.count
                let rank = (arr.firstIndex(where: { $0.0.uppercased() == teamNumber.uppercased() }) ?? (total - 1)) + 1

                out.append(
                    TeamPastPrediction(
                        event: evCopy,
                        teamNumber: teamNumber,
                        teamTrueSkill: myTS,
                        teamRankInEventByTS: rank,
                        totalTeams: total,
                        predictedWin: favored(rank: rank, total: total)
                    )
                )
            }

            DispatchQueue.main.async {
                self.predictions = out
                self.loading = false
                if out.isEmpty {
                    self.errorText = "No predictions available."
                }
            }
        }
    }

    private func loc(_ e: Event) -> String {
        [e.city, e.region, e.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
            .replacingOccurrences(of: "United States", with: "USA")
    }

    private func dateLine(_ e: Event) -> String {
        if let s = e.start, let end = e.end {
            return "\(s.formatted(date: .abbreviated, time: .omitted)) → \(end.formatted(date: .abbreviated, time: .omitted))"
        }
        return "—"
    }

    var body: some View {
        ZStack {
            LookupParallaxBackground()

            VStack(spacing: 14) {

                Spacer().frame(height: 70)

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(teamNumber.uppercased())
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)

                        Text("Past Event Predictions")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }

                    Spacer()

                    Button {
                        loadPredictions()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 46, height: 46)
                            .clearCard(cornerRadius: 16)
                    }
                }
                .padding(.horizontal)

                if loading {
                    ProgressView().tint(.white)
                    Spacer()
                } else if let errorText {
                    Text(errorText)
                        .foregroundColor(.white.opacity(0.75))
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal)
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(predictions) { p in
                                VStack(alignment: .leading, spacing: 10) {

                                    HStack {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(p.event.name)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundColor(.white)
                                                .lineLimit(2)

                                            Text(loc(p.event))
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(.white.opacity(0.72))
                                                .lineLimit(1)

                                            Text(dateLine(p.event))
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundColor(.white.opacity(0.62))
                                                .lineLimit(1)
                                        }

                                        Spacer()

                                        Text(p.predictedWin ? "FAVORED" : "UPSET?")
                                            .font(.system(size: 13, weight: .heavy))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 10)
                                            .clearCard(cornerRadius: 18)
                                    }

                                    HStack(spacing: 10) {

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("TS RANK")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(.white.opacity(0.65))
                                            Text("#\(p.teamRankInEventByTS) / \(p.totalTeams)")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                        .padding(12)
                                        .clearCard(cornerRadius: 18)

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("TEAM TS")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(.white.opacity(0.65))
                                            Text(displayRoundedTenths(number: p.teamTrueSkill))
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                        .padding(12)
                                        .clearCard(cornerRadius: 18)

                                        Spacer()
                                    }
                                }
                                .padding(16)
                                .clearCard(cornerRadius: 26)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .onAppear { loadPredictions() }
        .tint(settings.buttonColor())
    }
}

// MARK: - Preview

struct Lookup_Previews: PreviewProvider {
    static var previews: some View {
        Lookup(lookup_type: .constant(0))
    }
}
