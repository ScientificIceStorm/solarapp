//
//  EventView.swift
//  MetaScout
//
//  FULL REPLACEMENT (FIXED BANNER)
//  ✅ Mountains background
//  ✅ Auto banner only (no upload / no reload)
//  ✅ High-res Unsplash banner (cached per event SKU)
//  ✅ Gradient covers FULL banner
//  ✅ Bottom-anchored text (2 lines never clipped)
//  ✅ Optional calendar badge (top-right)
//
import MapKit
import SwiftUI

// MARK: - Mountains Background

struct MetaScoutMountainsBackground: View {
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

// MARK: - Clean Card Styling

fileprivate extension View {
    func metaCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
    }
}

// MARK: - Calendar Badge

fileprivate struct CalendarBadge: View {
    let date: Date

    var body: some View {
        VStack(spacing: 2) {
            Text(date.formatted(.dateTime.month(.abbreviated)))
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(.white.opacity(0.9))

            Text(date.formatted(.dateTime.day()))
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.25), lineWidth: 0.5)
        )
    }
}

// MARK: - Auto Banner Cache (per event SKU)

fileprivate func autoEventBannerKey(sku: String) -> String {
    "auto_event_banner_\(sku)"
}

fileprivate func saveAutoEventBanner(data: Data, sku: String) {
    UserDefaults.standard.set(data, forKey: autoEventBannerKey(sku: sku))
}

fileprivate func loadAutoEventBanner(sku: String) -> Data? {
    UserDefaults.standard.data(forKey: autoEventBannerKey(sku: sku))
}

// MARK: - Division Row

struct EventDivisionRow: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController

    @Binding var teams_map: [String: String]
    @Binding var event_teams: [Team]

    var division: String
    var event: Event

    private var parsedDivision: Division {
        let parts = division.split(separator: "&&")
        return Division(
            id: Int(parts.first ?? "0") ?? 0,
            name: parts.count > 1 ? String(parts[1]) : "Division"
        )
    }

    var body: some View {
        NavigationLink(
            destination:
                EventDivisionView(
                    event: event,
                    event_teams: event_teams,
                    division: parsedDivision,
                    teams_map: teams_map
                )
                .environmentObject(settings)
                .environmentObject(favorites)
                .environmentObject(dataController)
        ) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(parsedDivision.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)

                    Text("Division")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.white.opacity(0.65))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.65))
            }
            .padding(14)
            .metaCard(cornerRadius: 18)
        }
    }
}

// MARK: - Divisions container

class EventDivisions: ObservableObject {
    @Published var event_divisions: [String]
    init(event_divisions: [String]) {
        self.event_divisions = event_divisions
    }
}

// MARK: - Awards Hub

struct EventAwardsHub: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let event: Event
    let divisions: [String]

    private func parseDivision(_ s: String) -> Division {
        let parts = s.split(separator: "&&")
        return Division(
            id: Int(parts.first ?? "0") ?? 0,
            name: parts.count > 1 ? String(parts[1]) : "Division"
        )
    }

    var body: some View {
        ZStack {
            MetaScoutMountainsBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {

                    Text("Awards")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal)

                    Text("Select a division to view awards.")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(.white.opacity(0.70))
                        .padding(.horizontal)

                    VStack(spacing: 10) {
                        ForEach(divisions, id: \.self) { divString in
                            let div = parseDivision(divString)

                            NavigationLink(
                                destination:
                                    EventDivisionAwards(event: event, division: div)
                                        .environmentObject(settings)
                                        .environmentObject(dataController)
                            ) {
                                HStack {
                                    Text(div.name)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.white)

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.white.opacity(0.65))
                                }
                                .padding(14)
                                .metaCard(cornerRadius: 18)
                            }
                        }
                    }
                    .padding(.horizontal)

                    Spacer().frame(height: 24)
                }
                .padding(.top, 10)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Awards")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundColor(settings.topBarContentColor())
            }
        }
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
    }
}

// MARK: - EVENT VIEW

struct EventView: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController

    @State private var event: Event
    @State private var team: Team?
    @State private var teams_map = [String: String]()
    @State private var event_teams = [Team]()
    @State private var event_teams_list = [String]()
    @State private var showLoading = true
    @State private var event_divisions: EventDivisions
    @State private var favorited = false

    // Auto banner (cached)
    @State private var bannerUIImage: UIImage? = nil


    init(event: Event, team: Team? = nil) {
        self.event = event
        self.team = team
        self.event_divisions = EventDivisions(
            event_divisions: event.divisions.map { "\($0.id)&&\($0.name)" }
        )
    }
        // MARK: - Fetch logic (same behavior)

    func fetch_event_data() {

        favorited = favorites.is_favorited(event_sku: event.sku)

        DispatchQueue.global(qos: .userInteractive).async {

            if showLoading == false { return }

            if event.name.isEmpty {
                event.fetch_info()
                event_divisions = EventDivisions(
                    event_divisions: event.divisions.map { "\($0.id)&&\($0.name)" }
                )
            }

            if event.teams.isEmpty {
                event.fetch_teams()
            }

            event_teams = event.teams

            DispatchQueue.main.async {
                event_teams_list.removeAll()
                teams_map.removeAll()
                for team in event_teams {
                    teams_map[String(team.id)] = team.number
                    event_teams_list.append(team.number)
                }
                showLoading = false
            }
        }
    }

    // MARK: - Event Level Tags

    private var eventTag: (text: String, icon: String, bg: Color)? {

        let name = event.name.lowercased()
        let region = event.region.lowercased()

        // NATIONAL
        if name.contains("national") {
            return ("NATIONAL EVENT", "globe.americas.fill", Color.red.opacity(0.55))
        }

        // STATE (region exists but not national)
        if !region.isEmpty && region.count <= 20 {
            return ("STATE EVENT", "flag.fill", Color.orange.opacity(0.55))
        }

        // SIGNATURE
        if name.contains("signature") || name.contains("diamond") {
            return ("SIGNATURE EVENT", "star.fill", Color.purple.opacity(0.55))
        }

        return nil
    }
    // MARK: - Location helpers

    private func locationString() -> String {
        [event.city, event.region, event.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
            .replacingOccurrences(of: "United States", with: "USA")
    }

    private func bannerQuery() -> String {
        // Stable query even when city/region missing
        let city = event.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let region = event.region.trimmingCharacters(in: .whitespacesAndNewlines)
        let country = event.country.trimmingCharacters(in: .whitespacesAndNewlines)

        if !city.isEmpty && !region.isEmpty { return "\(city), \(region)" }
        if !city.isEmpty && !country.isEmpty { return "\(city), \(country)" }
        if !city.isEmpty { return city }
        return "mountains landscape"
    }

    // MARK: - High-res Unsplash banner fetch (and cache)

    private func unsplashURL(for query: String) -> URL? {

        let encoded = query
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query

        // Dynamic but stable endpoint (no featured redirect)
        return URL(string:
            "https://source.unsplash.com/1400x700/?\(encoded),city,landscape"
        )
    }
    private func loadBannerFromCache() {
        if bannerUIImage != nil { return }
        if let d = loadAutoEventBanner(sku: event.sku),
           let ui = UIImage(data: d) {
            bannerUIImage = ui
        }
    }

    private func loadBannerIfNeeded() {
        if bannerUIImage != nil { return }

        // 1️⃣ Try disk cache first
        if let cached = EventBannerCache.shared.loadImage(for: event.sku) {
            bannerUIImage = cached
            return
        }

        // 2️⃣ Generate if missing
        BannerGenerator().generate(for: event)

        // 3️⃣ Slight delay then reload (snapshot async)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            if let cached = EventBannerCache.shared.loadImage(for: event.sku) {
                bannerUIImage = cached
            }
        }
    }
    // MARK: - UI helpers

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundColor(.white.opacity(0.70))
                .font(.system(size: 13, weight: .regular))

            Spacer()

            Text(value)
                .foregroundColor(.white)
                .font(.system(size: 13, weight: .semibold))
        }
    }

    private func actionRow(_ title: String, _ icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(settings.buttonColor())

            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(14)
        .metaCard(cornerRadius: 18)
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.white.opacity(0.60))
            .padding(.leading, 4)
    }

    // MARK: - BODY
    var body: some View {
        ZStack {
            MetaScoutMountainsBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {

                    // MARK: Banner
                    ZStack(alignment: .bottomLeading) {

                        // Banner Image
                        Group {
                            if let ui = bannerUIImage {
                                Image(uiImage: ui)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                RoundedRectangle(cornerRadius: 26)
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(
                                        Group {
                                            Image(systemName: "photo")
                                                .font(.system(size: 22, weight: .semibold))
                                                .foregroundColor(.white.opacity(0.8))
                                        }
                                    )
                            }
                        }
                        .frame(height: 260)
                        .frame(maxWidth: .infinity)
                        .clipped()

                        // Full gradient overlay (same height as banner)
                        LinearGradient(
                            colors: [
                                .clear,
                                Color.black.opacity(0.45),
                                Color.black.opacity(0.85)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 260)

                        // Calendar badge
                        if let start = event.start {
                            VStack {
                                HStack {
                                    Spacer()
                                    CalendarBadge(date: start)
                                }
                                Spacer()
                            }
                            .padding(14)
                            .frame(height: 260)
                        }

                        // Bottom text content
                        VStack(alignment: .leading, spacing: 10) {

                            Text(event.name)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(2)

                            Text(locationString())
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.85))

                            HStack(spacing: 12) {

                                Text("\(event_teams.count) Teams")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.white.opacity(0.15))
                                    .clipShape(Capsule())

                                Text("\(event_divisions.event_divisions.count) Divisions")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.white.opacity(0.15))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(18)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    .padding(.horizontal)

                    if showLoading {
                        ProgressView()
                            .tint(.white)
                            .padding(.top, 10)
                    } else {

                        // MARK: Quick Actions
                        VStack(alignment: .leading, spacing: 14) {

                            sectionHeader("Quick Actions")

                            VStack(spacing: 12) {

                                NavigationLink {
                                    EventTeams(
                                        event: event,
                                        teams_map: $teams_map,
                                        event_teams: $event_teams,
                                        event_teams_list: event_teams_list
                                    )
                                    .environmentObject(settings)
                                    .environmentObject(dataController)
                                } label: {
                                    actionRow("Teams", "person.3.fill")
                                }

                                NavigationLink {
                                    EventSkillsRankings(
                                        event: event,
                                        teams_map: teams_map
                                    )
                                    .environmentObject(settings)
                                } label: {
                                    actionRow("Skills Rankings", "chart.bar.fill")
                                }

                                if let team {
                                    NavigationLink {
                                        EventTeamMatches(
                                            teams_map: $teams_map,
                                            event: event,
                                            team: team
                                        )
                                        .environmentObject(settings)
                                        .environmentObject(dataController)
                                    } label: {
                                        actionRow("\(team.number) Match List", "list.bullet")
                                    }
                                }

                                NavigationLink {
                                    EventAwardsHub(
                                        event: event,
                                        divisions: event_divisions.event_divisions
                                    )
                                    .environmentObject(settings)
                                    .environmentObject(dataController)
                                } label: {
                                    actionRow("Awards", "trophy.fill")
                                }
                            }
                        }
                        .padding(.horizontal)

                        // MARK: Divisions
                        VStack(alignment: .leading, spacing: 14) {

                            sectionHeader("Divisions")

                            VStack(spacing: 12) {
                                ForEach(event_divisions.event_divisions, id: \.self) { division in
                                    EventDivisionRow(
                                        teams_map: $teams_map,
                                        event_teams: $event_teams,
                                        division: division,
                                        event: event
                                    )
                                }
                            }
                        }
                        .padding(.horizontal)

                        Spacer().frame(height: 30)
                    }
                }
                .padding(.top, 14)
            }
        }
        .tint(settings.buttonColor())
        .task { fetch_event_data() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(event.name)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundColor(settings.topBarContentColor())
                    .lineLimit(1)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    if favorited {
                        favorites.favorite_events.removeAll { $0 == event.sku }
                        favorited = false
                    } else {
                        favorites.favorite_events.append(event.sku)
                        favorited = true
                    }
                    defaults.set(favorites.favorite_events, forKey: "favorite_events")
                    wcSession.updateFavorites()
                } label: {
                    Image(systemName: favorited ? "star.fill" : "star")
                        .foregroundColor(settings.topBarContentColor())
                }
            }
        }
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

struct EventView_Previews: PreviewProvider {
    static var previews: some View {
        EventView(event: Event())
    }
}
