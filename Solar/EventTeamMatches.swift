
import SwiftUI
import CoreData
import ActivityKit

enum AlertText: String {
    case enabled = "Match updates enabled. Your upcoming and most recent matches will be shown on your lock screen."
    case disabled = "Match updates disabled. You may reenable them at any time."
    case missingMatches = "Could not start match updates. Please try again when the match list has been released."
    case missingPermission = "You have disabled Live Activities for VRC Solar. Please reenable them in the settings app."
}

// MARK: - Background (full page)

fileprivate struct MatchesParallaxBackground: View {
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
                        Color.black.opacity(0.18),
                        Color.black.opacity(0.32),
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

// MARK: - Semi-opaque card helper

fileprivate extension View {
    func readableCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.black.opacity(0.35)) // ✅ semi-opaque so list is readable
                    .background(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
    }

    func headerPill(cornerRadius: CGFloat = 14) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.black.opacity(0.55)) // ✅ more opaque for text clarity
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}

// MARK: - Match String Parsing

fileprivate struct MatchStringParts {
    let matchName: String
    let time: String
}

fileprivate func parseMatchString(_ raw: String) -> MatchStringParts? {
    let parts = raw.components(separatedBy: "&&")
    guard parts.count >= 9 else { return nil }

    return MatchStringParts(
        matchName: parts[1],
        time: parts[8]
    )
}

// MARK: - Wrapper Row
// Puts "Q1/Q2/..." ABOVE and makes it readable + semi-opaque row background

fileprivate struct MatchRowWrapper: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    @Binding var teams_map: [String: String]
    @Binding var event: Event
    @Binding var matches: [Match]
    @Binding var predictions: Bool
    @Binding var matchString: String
    @Binding var team: Team

    private var headerText: String {
        parseMatchString(matchString)?.matchName ?? ""
    }

    private var timeText: String {
        let t = parseMatchString(matchString)?.time ?? ""
        return t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "—" : t
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            // ✅ OPAQUE match label ABOVE (readable)
            HStack(spacing: 10) {
                Text(headerText)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.white)

                Spacer()

                Text(timeText)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.95))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .headerPill(cornerRadius: 16)

            // Existing row (kept)
            MatchRowView(
                event: $event,
                matches: $matches,
                teams_map: $teams_map,
                predictions: $predictions,
                matchString: $matchString,
                team: $team
            )
            .background(Color.clear)
        }
        .padding(14)
        .readableCard(cornerRadius: 22)
    }
}

// MARK: - Main

struct EventTeamMatches: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    @Binding var teams_map: [String: String]
    @State var event: Event
    @State var team: Team
    @State var division: Division?

    @State private var predictions = false
    @State private var calculating = false

    @State private var matches = [Match]()
    @State private var matches_list = [String]()

    @State private var showLoading = true
    @State private var showingTeamNotes = false

    @State private var alertText = AlertText.enabled
    @State private var showAlert = false

    @State var teamMatchNotes: [TeamMatchNote]? = nil

    private func updateDataSource() {
        dataController.fetchNotes(event: event, team: team) { fetchNotesResult in
            switch fetchNotesResult {
            case let .success(notes):
                self.teamMatchNotes = notes
            case .failure(_):
                print("Error fetching Core Data")
            }
        }
    }

    init(teams_map: Binding<[String: String]>, event: Event, team: Team, division: Division? = nil) {
        self._teams_map = teams_map
        self._event = State(initialValue: event)
        self._team = State(initialValue: team)
        self._division = State(initialValue: division)
    }

    // MARK: - Fetch logic (your existing logic)

    func fetch_info(predict: Bool = false) {
        DispatchQueue.global(qos: .userInteractive).async { [self] in

            var localMatches = [Match]()

            if self.team.id == 0 || self.team.number == "" {
                self.team = Team(id: self.team.id, number: self.team.number)
            }

            if division == nil {
                let m = self.team.matches_at(event: event)
                if !m.isEmpty {
                    self.division = m[0].division
                }
            }

            if let division {
                do {
                    self.event.fetch_matches(division: division)
                    try self.event.calculate_team_performance_ratings(division: division, forceRealCalculation: true)
                } catch {
                    print("Failed to calculate team performance ratings")
                }

                if let arr = self.event.matches[division] {
                    localMatches = arr.filter { $0.alliance_for(team: self.team) != nil }
                }
            }

            if predict, let division = division {
                do {
                    try self.event.predict_matches(division: division)
                } catch {
                    print("Failed to predict matches")
                }
            }

            let formatter = DateFormatter()
            formatter.dateFormat = "h:mm a"

            DispatchQueue.main.async {
                self.matches = localMatches
                self.matches_list.removeAll()

                var count = 0
                for match in localMatches {
                    var name = match.name
                    name.replace("Qualifier", with: "Q")
                    name.replace("Practice", with: "P")
                    name.replace("Final", with: "F")
                    name.replace("#", with: "")

                    let date: String = {
                        if let started = match.started {
                            return formatter.string(from: started)
                        } else if let scheduled = match.scheduled {
                            return formatter.string(from: scheduled)
                        } else {
                            return " "
                        }
                    }()

                    self.matches_list.append(
                        "\(count)&&\(name)&&\(match.red_alliance[0].id)&&\(match.red_alliance[1].id)&&\(match.blue_alliance[0].id)&&\(match.blue_alliance[1].id)&&\(match.red_score)&&\(match.blue_score)&&\(date)"
                    )

                    count += 1
                }

                self.showLoading = false
                self.calculating = false
            }
        }
    }

    // MARK: - Notes sheet

    private var filteredNotes: [TeamMatchNote] {
        (teamMatchNotes ?? []).filter { ($0.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines) != "" }
    }

    // MARK: - UI

    var body: some View {
        ZStack {
            MatchesParallaxBackground()

            VStack(spacing: 0) {

                if showLoading {
                    VStack {
                        Spacer()
                        ProgressView().tint(.white).padding()
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if matches.isEmpty {
                    VStack {
                        Spacer()
                        NoData()
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(matches_list.indices, id: \.self) { i in
                                MatchRowWrapper(
                                    teams_map: $teams_map,
                                    event: $event,
                                    matches: $matches,
                                    predictions: $predictions,
                                    matchString: Binding(
                                        get: { matches_list[i] },
                                        set: { matches_list[i] = $0 }
                                    ),
                                    team: $team
                                )
                                .environmentObject(settings)
                                .environmentObject(dataController)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 10)
                        .padding(.bottom, 28)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            updateDataSource()
            fetch_info()
        }
        .sheet(isPresented: $showingTeamNotes) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(team.number) Match Notes")
                        .font(.system(size: 22, weight: .bold))
                        .padding(.top, 6)

                    if filteredNotes.isEmpty {
                        Text("No notes")
                            .foregroundColor(.secondary)
                    } else {
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(filteredNotes, id: \.self) { note in
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(note.match_name ?? "Unknown Match")
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundStyle(
                                                note.winning_alliance == 0
                                                ? (note.played ? Color.yellow : Color.primary)
                                                : (note.winning_alliance == note.team_alliance ? Color.green : Color.red)
                                            )

                                        Text(note.note ?? "")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.primary)
                                    }
                                    .padding(14)
                                    .background(Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                            }
                            .padding(.vertical, 6)
                        }
                    }

                    Spacer()
                }
                .padding(.horizontal, 16)
                .navigationTitle("Notes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { showingTeamNotes = false }
                    }
                }
            }
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text(alertText.rawValue), dismissButton: .default(Text("OK")))
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("\(team.number) Match List")
                    .fontWeight(.medium)
                    .font(.system(size: 19))
                    .foregroundColor(settings.topBarContentColor())
            }

            ToolbarItemGroup(placement: .navigationBarTrailing) {

                // Live Activities
                if #available(iOS 16.2, *) {
                    Button {
                        if ActivityAuthorizationInfo().areActivitiesEnabled {
                            self.showAlert = false
                            Task {
                                do {
                                    if !activities.matchUpdatesActive(event: self.event, team: self.team) {
                                        DispatchQueue.main.async {
                                            self.alertText = AlertText.enabled
                                            self.showAlert = true
                                        }
                                        try await activities.startMatchUpdatesActivity(
                                            event: self.event,
                                            team: self.team,
                                            matches: self.matches
                                        )
                                    } else {
                                        DispatchQueue.main.async {
                                            self.alertText = AlertText.disabled
                                            self.showAlert = false
                                        }
                                        await activities.endMatchUpdatesActivity(event: self.event, team: self.team)
                                    }
                                } catch {
                                    DispatchQueue.main.async {
                                        self.alertText = AlertText.missingMatches
                                        self.showAlert = true
                                    }
                                }
                            }
                        } else {
                            self.alertText = AlertText.missingPermission
                            self.showAlert = true
                        }
                    } label: {
                        if ActivityAuthorizationInfo().areActivitiesEnabled {
                            if !activities.matchUpdatesActive(event: self.event, team: self.team) && matches.count >= 2 {
                                Image(systemName: "bell")
                                    .foregroundColor(settings.topBarContentColor())
                            } else if matches.count >= 2 {
                                Image(systemName: "bell.fill")
                                    .foregroundColor(settings.topBarContentColor())
                            } else {
                                Image(systemName: "bell.slash")
                                    .foregroundColor(settings.topBarContentColor())
                            }
                        } else {
                            Image(systemName: "bell.slash")
                                .foregroundColor(settings.topBarContentColor())
                        }
                    }
                }

                // Notes
                Button {
                    showingTeamNotes = true
                } label: {
                    Image(systemName: "note.text")
                        .foregroundColor(settings.topBarContentColor())
                }

                // Predictions
                Button {
                    if matches.isEmpty { return }
                    predictions.toggle()
                    calculating = true
                    fetch_info(predict: predictions)
                } label: {
                    if calculating && predictions {
                        ProgressView()
                            .foregroundColor(settings.topBarContentColor())
                    } else if predictions {
                        Image(systemName: "bolt.fill")
                            .foregroundColor(settings.topBarContentColor())
                    } else if !matches.isEmpty {
                        Image(systemName: "bolt")
                            .foregroundColor(settings.topBarContentColor())
                    } else {
                        Image(systemName: "bolt.slash")
                            .foregroundColor(settings.topBarContentColor())
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
    }
}

struct EventTeamMatches_Previews: PreviewProvider {
    static var previews: some View {
        EventTeamMatches(teams_map: .constant([String: String]()), event: Event(), team: Team())
    }
}
