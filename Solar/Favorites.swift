
import SwiftUI

// MARK: CalendarBadge Seciotn s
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
                .background(.ultraThinMaterial.opacity(0.4))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.25), lineWidth: 0.5)
        )
    }
}

// MARK: - Favorite Storage

class FavoriteStorage: ObservableObject {
    @Published var favorite_teams: [String]
    @Published var favorite_events: [String]

    init(favorite_teams: [String], favorite_events: [String]) {
        self.favorite_teams = favorite_teams
        self.favorite_events = favorite_events.sorted()
        self.sort_teams()
    }

    public func teams_as_array() -> [String] {
        return favorite_teams
    }

    public func sort_teams() {
        self.favorite_teams.sort()
        self.favorite_teams.sort(by: {
            (Int($0.filter("0123456789".contains)) ?? 0) <
            (Int($1.filter("0123456789".contains)) ?? 0)
        })
    }

    public func is_favorited(event_sku: String) -> Bool {
        return self.favorite_events.contains(event_sku)
    }
}

// MARK: - UserDefaults: My Team

enum MyTeamDefaults {
    static let key = "my_team_number"

    static func get() -> String? {
        let v = defaults.string(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return v.isEmpty ? nil : v
    }

    static func set(_ team: String) {
        defaults.set(team.uppercased(), forKey: key)
    }

    static func clear() {
        defaults.removeObject(forKey: key)
    }
}

// MARK: - Banner Storage Keys

fileprivate func eventBannerKey(sku: String) -> String {
    "event_banner_\(sku)"
}

fileprivate func autoEventBannerKey(sku: String) -> String {
    "auto_event_banner_\(sku)"
}

fileprivate func loadEventBannerData(sku: String) -> Data? {
    UserDefaults.standard.data(forKey: eventBannerKey(sku: sku))
}

fileprivate func loadAutoEventBannerData(sku: String) -> Data? {
    UserDefaults.standard.data(forKey: autoEventBannerKey(sku: sku))
}

fileprivate func loadEventBannerUIImage(sku: String) -> UIImage? {
    if let d = loadEventBannerData(sku: sku), let ui = UIImage(data: d) {
        return ui
    }
    if let d = loadAutoEventBannerData(sku: sku), let ui = UIImage(data: d) {
        return ui
    }
    return nil
}

// MARK: - Design System

fileprivate struct DesignTokens {
    // Spacing
    static let spacingXS: CGFloat = 4
    static let spacingS: CGFloat = 8
    static let spacingM: CGFloat = 12
    static let spacingL: CGFloat = 16
    static let spacingXL: CGFloat = 24
    static let spacingXXL: CGFloat = 32
    
    // Corner Radii
    static let radiusS: CGFloat = 12
    static let radiusM: CGFloat = 16
    static let radiusL: CGFloat = 20
    static let radiusXL: CGFloat = 24
    
    // Card styling
    static let cardBackground = Color.white.opacity(0.06)
    static let cardBorder = Color.white.opacity(0.08)
    static let cardShadow = Color.black.opacity(0.15)
    
    // Text colors
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.7)
    static let textTertiary = Color.white.opacity(0.5)
    
    // Accent
    static let accentPrimary = Color(red: 0.4, green: 0.7, blue: 1.0) // Soft blue
    static let accentWarm = Color(red: 1.0, green: 0.6, blue: 0.4) // Soft coral
}

// MARK: - Typography

fileprivate extension Font {

    static func redHat(_ name: String, size: CGFloat, weight: Font.Weight = .regular) -> Font {
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        } else {
            return .system(size: size, weight: weight)
        }
    }

    static func displayLarge() -> Font {
        redHat("RedHatDisplay-Bold", size: 34, weight: .bold)
    }

    static func displayMedium() -> Font {
        redHat("RedHatDisplay-Bold", size: 28, weight: .bold)
    }

    static func displaySmall() -> Font {
        redHat("RedHatDisplay-SemiBold", size: 22, weight: .semibold)
    }

    static func headline() -> Font {
        redHat("RedHatDisplay-SemiBold", size: 17, weight: .semibold)
    }

    static func headlineSmall() -> Font {
        redHat("RedHatDisplay-SemiBold", size: 15, weight: .semibold)
    }

    static func bodyLarge() -> Font {
        redHat("RedHatDisplay-Medium", size: 16, weight: .medium)
    }

    static func bodyRegular() -> Font {
        redHat("RedHatDisplay-Regular", size: 15, weight: .regular)
    }

    static func bodySmall() -> Font {
        redHat("RedHatDisplay-Regular", size: 13, weight: .regular)
    }

    static func labelMedium() -> Font {
        redHat("RedHatDisplay-SemiBold", size: 12, weight: .semibold)
    }

    static func labelSmall() -> Font {
        redHat("RedHatDisplay-Medium", size: 11, weight: .medium)
    }

    static func caption() -> Font {
        redHat("RedHatDisplay-Regular", size: 11, weight: .regular)
    }

    static func statLarge() -> Font {
        redHat("RedHatDisplay-Bold", size: 24, weight: .bold)
    }

    static func statMedium() -> Font {
        redHat("RedHatDisplay-SemiBold", size: 18, weight: .semibold)
    }
}

// MARK: - Card Styles

fileprivate extension View {
    func cardStyle(radius: CGFloat = DesignTokens.radiusL) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(DesignTokens.cardBackground)
                    .background(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(.ultraThinMaterial.opacity(0.3))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(DesignTokens.cardBorder, lineWidth: 0.5)
            )
    }
    
    func elevatedCardStyle(radius: CGFloat = DesignTokens.radiusL) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.15), Color.white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            )
            .shadow(color: DesignTokens.cardShadow, radius: 12, x: 0, y: 4)
    }
    
    func subtleButtonStyle(radius: CGFloat = DesignTokens.radiusM) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5)
            )
    }
}

// MARK: - Greeting

fileprivate func timeGreeting() -> String {
    let hour = Calendar.current.component(.hour, from: Date())
    switch hour {
    case 5..<12: return "Good morning"
    case 12..<17: return "Good afternoon"
    default: return "Good evening"
    }
}

// MARK: - Models

struct FavoriteTeamStats {
    var team: Team = Team()
    var vrc: VRCDataAnalysis = VRCDataAnalysis()
    var world: WorldSkills = WorldSkills(team: Team())
    var avgRank: Double = 0.0
}

// MARK: - Background

struct FavoritesBackground: View {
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
                    stops: [
                        .init(color: Color.black.opacity(0.3), location: 0),
                        .init(color: Color.black.opacity(0.5), location: 0.5),
                        .init(color: Color.black.opacity(0.75), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Section Header

fileprivate struct SectionHeader: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionLabel: String? = nil
    
    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .font(.headline())
                .foregroundColor(DesignTokens.textPrimary)
                .tracking(0.3)
            
            Spacer()
            
            if let action = action, let label = actionLabel {
                Button(action: action) {
                    Text(label)
                        .font(.labelMedium())
                        .foregroundColor(DesignTokens.accentPrimary)
                }
            }
        }
        .padding(.horizontal, DesignTokens.spacingL)
    }
}

// MARK: - My Team Welcome Sheet

struct MyTeamWelcomeSheet: View {

    @EnvironmentObject var settings: UserSettings
    @Environment(\.dismiss) private var dismiss

    @State private var teamInput: String = ""
    @State private var errorText: String? = nil
    @FocusState private var isInputFocused: Bool
    
    let onSave: (String) -> Void

    var body: some View {
        ZStack {
            FavoritesBackground().opacity(0.95)

            VStack(spacing: DesignTokens.spacingXL) {
                Spacer()

                // Icon
                Image(systemName: "flag.pattern.checkered")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [DesignTokens.accentPrimary, DesignTokens.accentPrimary.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .padding(.bottom, DesignTokens.spacingS)

                VStack(spacing: DesignTokens.spacingS) {
                    Text("Welcome to MetaScout")
                        .font(.displaySmall())
                        .foregroundColor(DesignTokens.textPrimary)

                    Text("Enter your team number to personalize\nyour experience")
                        .font(.bodySmall())
                        .foregroundColor(DesignTokens.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }

                Spacer().frame(height: DesignTokens.spacingM)

                VStack(spacing: DesignTokens.spacingM) {
                    VStack(alignment: .leading, spacing: DesignTokens.spacingXS) {
                        TextField("", text: $teamInput, prompt: Text("e.g. 98601Y").foregroundColor(DesignTokens.textTertiary))
                            .textInputAutocapitalization(.characters)
                            .disableAutocorrection(true)
                            .font(.statMedium())
                            .foregroundColor(DesignTokens.textPrimary)
                            .multilineTextAlignment(.center)
                            .focused($isInputFocused)
                            .padding(.vertical, DesignTokens.spacingL)
                            .padding(.horizontal, DesignTokens.spacingL)
                            .cardStyle(radius: DesignTokens.radiusM)
                        
                        if let errorText {
                            Text(errorText)
                                .font(.caption())
                                .foregroundColor(Color.red.opacity(0.9))
                                .padding(.horizontal, DesignTokens.spacingS)
                        }
                    }

                    Button {
                        let t = teamInput
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .uppercased()

                        guard !t.isEmpty else {
                            errorText = "Please enter a team number"
                            return
                        }
                        guard t.rangeOfCharacter(from: .decimalDigits) != nil else {
                            errorText = "Invalid team number format"
                            return
                        }

                        onSave(t)
                        dismiss()
                    } label: {
                        Text("Continue")
                            .font(.headlineSmall())
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, DesignTokens.spacingL)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                                    .fill(DesignTokens.accentPrimary)
                            )
                    }
                    
                    Button {
                        dismiss()
                    } label: {
                        Text("Skip for now")
                            .font(.bodySmall())
                            .foregroundColor(DesignTokens.textTertiary)
                    }
                    .padding(.top, DesignTokens.spacingS)
                }
                .padding(.horizontal, DesignTokens.spacingXXL)

                Spacer()
                Spacer()
            }
        }
        .presentationDetents([.large])
        .onAppear { isInputFocused = true }
    }
}

// MARK: - My Team Card

// MARK: - My Team Card (FIXED LOADING + UPCOMING LOGIC)

struct MyTeamCard: View {
    
    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let teamNumber: String

    @State private var loading = true
    @State private var nextEvent: Event? = nil
    @State private var teamsMapForEvent: [String: String] = [:]
    @State private var nextMatch: Match? = nil
    @State private var myAlliance: Alliance? = nil

    private func locationString(_ event: Event) -> String {
        [event.city, event.region, event.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
            .replacingOccurrences(of: "United States", with: "USA")
    }

    // ✅ FIXED: better loading + filtering
    private func fetchNextEvent() {
        loading = true
        nextEvent = nil
        nextMatch = nil
        teamsMapForEvent = [:]

        DispatchQueue.global(qos: .userInitiated).async {
            let t = Team(number: teamNumber)
            guard t.id != 0 else {
                DispatchQueue.main.async { loading = false }
                return
            }

            let data = SolarAPI.robotevents_request(
                request_url: "/teams/\(t.id)/events",
                params: [
                    "season": API.selected_season_id(),
                    "per_page": 250
                ]
            )

            let events = data.map { Event(fetch: false, data: $0) }
            let now = Date()

            // ✅ keep events with missing dates instead of dropping
            let upcoming = events
                .filter { ev in
                    if let start = ev.start { return start >= now }
                    if let end = ev.end { return end >= now }
                    return true
                }
                .sorted { ($0.start ?? .distantFuture) < ($1.start ?? .distantFuture) }

            DispatchQueue.main.async {
                self.nextEvent = upcoming.first
                self.loading = false
            }
        }
    }

    private func fetchNextMatch(for event: Event) {
        DispatchQueue.global(qos: .userInitiated).async {
            if event.divisions.isEmpty {
                event.fetch_info()
            }

            guard let division = event.divisions.first else {
                DispatchQueue.main.async { nextMatch = nil }
                return
            }

            event.fetch_matches(division: division)
            let matches = event.matches[division] ?? []

            let upcoming = matches
                .filter { !$0.completed() && $0.scheduled != nil }
                .sorted { ($0.scheduled ?? .distantFuture) < ($1.scheduled ?? .distantFuture) }

            guard let match = upcoming.first else {
                DispatchQueue.main.async { nextMatch = nil }
                return
            }

            let team = Team(number: teamNumber)
            let alliance = match.alliance_for(team: team)

            DispatchQueue.main.async {
                self.nextMatch = match
                self.myAlliance = alliance
            }
        }
    }

    private func buildTeamsMapIfNeeded(for event: Event) {
        guard teamsMapForEvent.isEmpty else { return }

        DispatchQueue.global(qos: .userInitiated).async {
            var ev = event
            if ev.teams.isEmpty {
                ev.fetch_teams()
            }

            var map: [String: String] = [:]

            for team in ev.teams {
                let key = String(team.id)
                if map[key] == nil {
                    map[key] = team.number
                }
            }


            DispatchQueue.main.async {
                self.teamsMapForEvent = map
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingL) {
            
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MY TEAM")
                        .font(.labelSmall())
                        .foregroundColor(DesignTokens.textTertiary)
                        .tracking(1.2)

                    Text(teamNumber)
                        .font(.displayMedium())
                        .foregroundColor(DesignTokens.textPrimary)
                }

                Spacer()

                NavigationLink {
                    TeamInfoView(teamNumber: teamNumber)
                        .environmentObject(wcSession)
                        .environmentObject(settings)
                        .environmentObject(dataController)
                } label: {
                    Image(systemName: "arrow.right")
                        .frame(width: 40, height: 40)
                        .subtleButtonStyle(radius: DesignTokens.radiusS)
                }
            }

            // ✅ LOADING STATE
            if loading {
                HStack {
                    ProgressView()
                    Text("Loading upcoming event…")
                        .font(.bodySmall())
                        .foregroundColor(DesignTokens.textTertiary)
                }
                .padding(.vertical, DesignTokens.spacingL)
            }

            // ✅ EVENT STATE
            else if let ev = nextEvent {
                
                NavigationLink {
                    EventView(event: ev, team: Team(number: teamNumber))
                        .environmentObject(wcSession)
                        .environmentObject(settings)
                        .environmentObject(dataController)
                } label: {

                    ZStack(alignment: .topTrailing) {

                        // Background image / fallback
                        EventBannerView(event: ev, height: 160, cornerRadius: 20)

                        // Dark fade (stronger at bottom)
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: Color.black.opacity(0.25), location: 0.45),
                                .init(color: Color.black.opacity(0.75), location: 0.78),
                                .init(color: Color.black.opacity(0.92), location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 160)
                        .frame(maxWidth: .infinity)

                        // Calendar badge (top-right)
                        if let start = ev.start {
                            CalendarBadge(date: start)
                                .padding(12)
                        }

                        // ✅ Bottom-safe text area that cannot be clipped
                        VStack(spacing: 0) {
                            Spacer(minLength: 0)

                            // This spacer guarantees space for 2 lines + subtitle at the bottom.
                            // If text is shorter, it just looks like padding.
                            VStack(alignment: .leading, spacing: 6) {
                                Text("NEXT EVENT")
                                    .font(.labelSmall())
                                    .foregroundColor(.white.opacity(0.75))
                                    .tracking(1)

                                Text(ev.name)
                                    .font(.headlineSmall())
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)

                                HStack(spacing: 6) {
                                    Image(systemName: "mappin.and.ellipse")
                                        .font(.system(size: 11, weight: .regular))
                                        .foregroundColor(.white.opacity(0.85))
                                    Text(locationString(ev))
                                        .foregroundColor(.white.opacity(0.85))
                                        .lineLimit(1)
                                }
                                .font(.caption())
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                // extra bottom legibility + ensures layout has "real" space
                                Color.black.opacity(0.001)
                            )
                        }
                        .frame(height: 160)
                        .frame(maxWidth: .infinity, alignment: .bottomLeading)
                    }
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                            .strokeBorder(DesignTokens.cardBorder, lineWidth: 0.5)
                    )
                }
                .buttonStyle(.plain)
                .onAppear {
                    fetchNextMatch(for: ev)
                    buildTeamsMapIfNeeded(for: ev)
                }


                if let match = nextMatch {
                    NextMatchCard(match: match, myAlliance: myAlliance)
                }
            }

            // ✅ TRUE EMPTY STATE (only after load finished)
            else {
                Text("No upcoming events found")
                    .font(.bodySmall())
                    .foregroundColor(DesignTokens.textTertiary)
                    .padding(.vertical, DesignTokens.spacingL)
            }
        }
        .padding(DesignTokens.spacingL)
        .elevatedCardStyle(radius: DesignTokens.radiusXL)
        .onAppear { fetchNextEvent() }
    }
}

// MARK: - Favorite Team Card

struct FavoriteTeamCard: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let teamNumber: String

    @State private var loading = true
    @State private var stats = FavoriteTeamStats()

    private func fetchStats() {
        loading = true
        let num = teamNumber.uppercased()

        DispatchQueue.global(qos: .userInteractive).async {
            let t = Team(number: num)
            if t.id == 0 {
                DispatchQueue.main.async { loading = false }
                return
            }

            let vrcData = API.vrc_data_analysis_for(team: t, fetch_re_match_statistics: true)
            let ws = API.world_skills_for(team: t) ?? WorldSkills(team: t, data: [String: Any]())
            let avg = t.average_ranking()

            DispatchQueue.main.async {
                stats.team = t
                stats.vrc = vrcData
                stats.world = ws
                stats.avgRank = avg
                loading = false
            }
        }
    }

    private func safeRankText(_ rank: Int) -> String {
        if rank <= 0 { return "—" }
        return "#\(rank)"
    }

    private func wlText(_ vrc: VRCDataAnalysis) -> String {
        let total = vrc.total_wins + vrc.total_losses + vrc.total_ties
        if total <= 0 { return "—" }
        return "\(vrc.total_wins)-\(vrc.total_losses)-\(vrc.total_ties)"
    }

    var body: some View {
        NavigationLink {
            TeamInfoView(teamNumber: teamNumber)
                .environmentObject(wcSession)
                .environmentObject(settings)
                .environmentObject(dataController)
        } label: {
            VStack(alignment: .leading, spacing: DesignTokens.spacingM) {
                
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(teamNumber)
                            .font(.displaySmall())
                            .foregroundColor(DesignTokens.textPrimary)
                        
                        if !stats.team.name.isEmpty {
                            Text(stats.team.name)
                                .font(.bodySmall())
                                .foregroundColor(DesignTokens.textSecondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DesignTokens.textTertiary)
                }

                if loading {
                    ProgressView()
                        .tint(DesignTokens.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, DesignTokens.spacingS)
                } else {
                    // Stats Grid
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: DesignTokens.spacingS),
                        GridItem(.flexible(), spacing: DesignTokens.spacingS)
                    ], spacing: DesignTokens.spacingS) {
                        FavStatPill(title: "TrueSkill", value: safeRankText(stats.vrc.ts_ranking))
                        FavStatPill(title: "Skills Rank", value: safeRankText(stats.world.ranking))
                        FavStatPill(title: "Record", value: wlText(stats.vrc))
                        FavStatPill(title: "CCWM", value:
                            stats.vrc.ccwm != nil
                            ? displayRoundedTenths(number: stats.vrc.ccwm ?? 0)
                            : "—"
                        )
                    }                }
            }
            .padding(DesignTokens.spacingL)
            .elevatedCardStyle(radius: DesignTokens.radiusL)
        }
        .buttonStyle(.plain)
        .onAppear { fetchStats() }
    }
}

// MARK: - Favorite Event Card

struct FavoriteEventCard: View {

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
            ZStack {

                // MARK: Banner Image (correct scaling)
                if let ui = loadEventBannerUIImage(sku: event.sku) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 170)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [
                            Color(red: 0.22, green: 0.28, blue: 0.45),
                            Color(red: 0.12, green: 0.14, blue: 0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }

                // MARK: Dark gradient overlay
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: Color.black.opacity(0.55), location: 0.55),
                        .init(color: Color.black.opacity(0.9), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // MARK: Top-right calendar badge
                if let start = event.start {
                    VStack {
                        HStack {
                            Spacer()

                            CalendarBadge(date: start)
                        }
                        Spacer()
                    }
                    .padding(12)
                }

                // MARK: Bottom text content
                VStack(alignment: .leading, spacing: 6) {

                    Text(event.name)
                        .font(.headlineSmall())
                        .foregroundColor(.white)
                        .lineLimit(2)

                    // ✅ description now visible
                    // ✅ subtitle line that always exists
                    if let s = event.start, let e = event.end {
                        Text("\(s.formatted(date: .abbreviated, time: .omitted)) – \(e.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption())
                            .foregroundColor(Color.white.opacity(0.85))
                            .lineLimit(1)
                    }


                    HStack(spacing: 6) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 11))
                        Text(locationString())
                            .lineLimit(1)
                    }
                    .font(.caption())
                    .foregroundColor(Color.white.opacity(0.8))
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 170)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusL, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.radiusL)
                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
            )

            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusL, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.radiusL, style: .continuous)
                    .strokeBorder(DesignTokens.cardBorder, lineWidth: 0.5)
            )
            .shadow(color: DesignTokens.cardShadow, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty State Card

fileprivate struct EmptyStateCard: View {
    let icon: String
    let message: String
    let buttonLabel: String
    let action: () -> Void
    
    var body: some View {
        VStack(spacing: DesignTokens.spacingM) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .light))
                .foregroundColor(DesignTokens.textTertiary)
            
            Text(message)
                .font(.bodySmall())
                .foregroundColor(DesignTokens.textSecondary)
                .multilineTextAlignment(.center)
            
            Button(action: action) {
                HStack(spacing: DesignTokens.spacingS) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .semibold))
                    Text(buttonLabel)
                        .font(.labelMedium())
                }
                .foregroundColor(DesignTokens.accentPrimary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.spacingXL)
        .padding(.horizontal, DesignTokens.spacingL)
        .cardStyle(radius: DesignTokens.radiusL)
    }
}

// MARK: - Stat Pill (Favorites design-system variant)

fileprivate struct FavStatPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spacingXS) {
            Text(title)
                .font(.labelSmall())
                .foregroundColor(DesignTokens.textSecondary)
                .lineLimit(1)

            Text(value)
                .font(.statMedium())
                .foregroundColor(DesignTokens.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(DesignTokens.spacingM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle(radius: DesignTokens.radiusM)
    }
}

// MARK: - Favorites Page

struct Favorites: View {
    
    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager
    @State private var didAutoBounceOnce = false
    @State private var eventMap: [String: Event] = [:]
    @State private var loadingEvents = false
    /// Tracks which SKU set we last fetched so we re-fetch whenever the list changes.
    @State private var lastFetchedSKUs: [String] = []

    @Binding var tab_selection: Int
    @Binding var lookup_type: Int

    @State private var myTeamNumber: String? = MyTeamDefaults.get()
    @State private var showMyTeamWelcome = false
    private func refreshAll() async {
        await MainActor.run {
            loadFavoriteEvents(force: true)
        }
    }

    private func loadFavoriteEvents(force: Bool = false) {
        let skus = favorites.favorite_events
        guard !skus.isEmpty else {
            eventMap = [:]
            lastFetchedSKUs = []
            return
        }
        // Only re-fetch when the set of SKUs has actually changed (or forced).
        guard force || skus != lastFetchedSKUs else { return }
        lastFetchedSKUs = skus
        loadingEvents = true

        DispatchQueue.global(qos: .userInteractive).async {
            let data = SolarAPI.robotevents_request(
                request_url: "/events",
                params: ["sku": skus]
            )

            var map = [String: Event]()
            for eventData in data {
                let event = Event(fetch: false, data: eventData)
                map[event.sku] = event
            }

            DispatchQueue.main.async {
                self.eventMap = map
                self.loadingEvents = false
            }
        }
    }
    
    var body: some View {
        ZStack {
            FavoritesBackground()

            ScrollView(showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: DesignTokens.spacingXL) {

                    // Top Spacing
                    Spacer().frame(height: 60)

                    // Header
                    VStack(alignment: .leading, spacing: DesignTokens.spacingXS) {
                        Text(timeGreeting())
                            .font(.displayMedium())
                            .foregroundColor(DesignTokens.textPrimary)

                        Text("Your scouting dashboard")
                            .font(.bodyRegular())
                            .foregroundColor(DesignTokens.textSecondary)
                    }
                    .padding(.horizontal, DesignTokens.spacingL)
                    .padding(.bottom, DesignTokens.spacingS)

                    // My Team Section
                    if let myTeamNumber {
                        MyTeamCard(teamNumber: myTeamNumber)
                            .environmentObject(wcSession)
                            .environmentObject(settings)
                            .environmentObject(dataController)
                            .padding(.horizontal, DesignTokens.spacingL)

                    } else {
                        Button {
                            showMyTeamWelcome = true
                        } label: {
                            HStack(spacing: DesignTokens.spacingM) {
                                Image(systemName: "person.crop.circle.badge.plus")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundColor(DesignTokens.accentPrimary)
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Set up My Team")
                                        .font(.headlineSmall())
                                        .foregroundColor(DesignTokens.textPrimary)
                                    Text("Get personalized updates")
                                        .font(.caption())
                                        .foregroundColor(DesignTokens.textTertiary)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(DesignTokens.textTertiary)
                            }
                            .padding(DesignTokens.spacingL)
                            .elevatedCardStyle(radius: DesignTokens.radiusL)
                        }
                        .padding(.horizontal, DesignTokens.spacingL)
                    }

                    // Favorite Teams Section
                    VStack(alignment: .leading, spacing: DesignTokens.spacingM) {
                        SectionHeader(title: "Favorite Teams")

                        if favorites.favorite_teams.isEmpty {
                            EmptyStateCard(
                                icon: "star",
                                message: "Add teams to track their stats and upcoming matches",
                                buttonLabel: "Find Teams"
                            ) {
                                tab_selection = 3
                                lookup_type = 0
                            }
                            .padding(.horizontal, DesignTokens.spacingL)
                        } else {
                            VStack(spacing: DesignTokens.spacingM) {
                                ForEach(favorites.favorite_teams, id: \.self) { team in
                                    FavoriteTeamCard(teamNumber: team)
                                        .environmentObject(wcSession)
                                        .environmentObject(settings)
                                        .environmentObject(dataController)
                                }
                            }
                            .padding(.horizontal, DesignTokens.spacingL)
                        }
                    }

                    // Favorite Events Section
                    VStack(alignment: .leading, spacing: DesignTokens.spacingM) {
                        SectionHeader(title: "Favorite Events")

                        if favorites.favorite_events.isEmpty {
                            EmptyStateCard(
                                icon: "calendar.badge.plus",
                                message: "Add events to quickly access schedules and results",
                                buttonLabel: "Find Events"
                            ) {
                                tab_selection = 3
                                lookup_type = 1
                            }
                            .padding(.horizontal, DesignTokens.spacingL)

                        } else if loadingEvents {
                            HStack {
                                ProgressView()
                                    .tint(DesignTokens.textSecondary)
                                Text("Loading events...")
                                    .font(.bodySmall())
                                    .foregroundColor(DesignTokens.textTertiary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, DesignTokens.spacingXL)

                        } else {
                            VStack(spacing: DesignTokens.spacingM) {
                                ForEach(favorites.favorite_events, id: \.self) { sku in
                                    if let event = eventMap[sku] {
                                        FavoriteEventCard(event: event)
                                            .environmentObject(wcSession)
                                            .environmentObject(settings)
                                            .environmentObject(dataController)
                                    }
                                }
                            }
                            .padding(.horizontal, DesignTokens.spacingL)
                        }
                    }

                    // Change My Team Button
                    if myTeamNumber != nil {
                        Button {
                            MyTeamDefaults.clear()
                            myTeamNumber = nil
                            showMyTeamWelcome = true
                        } label: {
                            Text("Change My Team")
                                .font(.labelMedium())
                                .foregroundColor(DesignTokens.textTertiary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, DesignTokens.spacingL)
                    }

                    // Bottom Spacing
                    Spacer().frame(height: 60)
                }
            }
            .refreshable {
                await refreshAll()
            }

        }
        .onAppear {
            navigation_bar_manager.title = "Favorites"
            myTeamNumber = MyTeamDefaults.get()
            showMyTeamWelcome = (myTeamNumber == nil)
            loadFavoriteEvents()

            guard !didAutoBounceOnce else { return }
            didAutoBounceOnce = true

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                if tab_selection == 0 {
                    tab_selection = 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        tab_selection = 0
                    }
                }
            }
        }


        .onChange(of: tab_selection) { newValue in
            if newValue == 0 {
                loadFavoriteEvents(force: true)
            }
        }
        .onChange(of: favorites.favorite_events) { _ in
            loadFavoriteEvents(force: true)
        }
        .sheet(isPresented: $showMyTeamWelcome) {
            MyTeamWelcomeSheet { team in
                MyTeamDefaults.set(team)
                myTeamNumber = team
            }
            .environmentObject(settings)
        }
    }
}

// MARK: - Preview

struct Favorites_Previews: PreviewProvider {
    static var previews: some View {
        Favorites(tab_selection: .constant(0), lookup_type: .constant(0))
    }
}
// MARK: - Next Match Card

fileprivate struct NextMatchCard: View {
    let match: Match
    let myAlliance: Alliance?

    private var accentColor: Color {
        switch myAlliance {
        case .red:  return Color.red.opacity(0.35)
        case .blue: return Color.blue.opacity(0.35)
        default:    return Color.white.opacity(0.08)
        }
    }

    private func teams(_ list: [Team]) -> String {
        list.map { $0.number }.joined(separator: "  ·  ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            HStack {
                Text("NEXT MATCH")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))

                Spacer()

                if let time = match.scheduled {
                    Text(time.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.85))
                }
            }

            HStack(spacing: 12) {

                VStack(alignment: .leading, spacing: 4) {
                    Text("RED")
                        .font(.caption2)
                        .foregroundColor(.red)

                    Text(teams(match.red_alliance))
                        .font(.footnote)
                        .foregroundColor(.white)
                        .lineLimit(1)
                }

                Spacer()

                Text("vs")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("BLUE")
                        .font(.caption2)
                        .foregroundColor(.blue)

                    Text(teams(match.blue_alliance))
                        .font(.footnote)
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
            }

            if !match.field.isEmpty {
                Text("Field \(match.field)")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(accentColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
        )
    }
}
