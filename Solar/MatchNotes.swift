
import SwiftUI
import CoreData

// MARK: - Background (same style as your other pages)

fileprivate struct MatchNotesParallaxBackground: View {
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

// MARK: - Glass helper

fileprivate extension View {
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}

// MARK: - STAR RATING

struct StarRatingView: View {
    @Binding var rating: Int
    let max = 5

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...max, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .foregroundColor(.yellow)
                    .onTapGesture { rating = i }
            }
        }
    }
}

// MARK: - NOTE ENCODING/DECODING (ratings + auton type + awp)

private struct ParsedNoteData {
    var auton: Int = 0
    var driver: Int = 0
    var overall: Int = 0

    var autonType: String = "none" // none/left/right/solo/other
    var awp: Bool = false

    var noteText: String = ""
}

private enum NoteCodec {

    private static let rOpen = "[[R]]"
    private static let rClose = "[[/R]]"
    private static let aOpen = "[[A]]"
    private static let aClose = "[[/A]]"

    static func decode(_ raw: String?) -> ParsedNoteData {
        var out = ParsedNoteData()
        let text = raw ?? ""

        if let r = extractBlock(text, open: rOpen, close: rClose) {
            for p in r.split(separator: ";") {
                if p.starts(with: "a=") { out.auton = Int(p.dropFirst(2)) ?? 0 }
                if p.starts(with: "d=") { out.driver = Int(p.dropFirst(2)) ?? 0 }
                if p.starts(with: "o=") { out.overall = Int(p.dropFirst(2)) ?? 0 }
            }
        }

        if let a = extractBlock(text, open: aOpen, close: aClose) {
            for p in a.split(separator: ";") {
                if p.starts(with: "t=") { out.autonType = String(p.dropFirst(2)) }
                if p.starts(with: "awp=") { out.awp = (Int(p.dropFirst(4)) ?? 0) == 1 }
            }
        }

        out.noteText = stripBlocks(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return out
    }

    static func encode(auton: Int, driver: Int, overall: Int, autonType: String, awp: Bool, noteText: String) -> String {
        let ratings = "\(rOpen)a=\(auton);d=\(driver);o=\(overall)\(rClose)"
        let meta = "\(aOpen)t=\(autonType);awp=\(awp ? 1 : 0)\(aClose)"
        return ratings + meta + noteText
    }

    private static func extractBlock(_ s: String, open: String, close: String) -> String? {
        guard let start = s.range(of: open),
              let end = s.range(of: close),
              start.upperBound <= end.lowerBound else { return nil }
        return String(s[start.upperBound..<end.lowerBound])
    }

    private static func stripBlocks(_ s: String) -> String {
        var out = s
        out = removeBlock(out, open: rOpen, close: rClose)
        out = removeBlock(out, open: aOpen, close: aClose)
        return out
    }

    private static func removeBlock(_ s: String, open: String, close: String) -> String {
        var out = s
        while let start = out.range(of: open),
              let end = out.range(of: close),
              start.lowerBound < end.upperBound {
            out.removeSubrange(start.lowerBound..<end.upperBound)
        }
        return out
    }
}

// MARK: - SAFE RANK LOOKUP (NO hard types)

private enum RuntimeRankLookup {

    static func eventRank(teamId: Int, in event: Event) -> Int? {
        for (_, arr) in event.rankings {
            for item in arr {
                if let tid = extractTeamId(fromAnyRankingItem: item), tid == teamId {
                    if let r = extractRank(fromAnyRankingItem: item) { return r }
                }
            }
        }
        return nil
    }

    static func skillsRank(teamId: Int, in event: Event) -> Int? {
        let em = Mirror(reflecting: event)
        for child in em.children {
            guard let anyArr = child.value as? [Any], !anyArr.isEmpty else { continue }

            let elementType = String(reflecting: type(of: anyArr[0]))
            guard elementType.lowercased().contains("skill") else { continue }

            for item in anyArr {
                let m = Mirror(reflecting: item)
                if let tid = extractTeamId(fromMirror: m), tid == teamId {
                    if let r = extractRank(fromMirror: m) { return r }
                }
            }
        }
        return nil
    }

    private static func extractTeamId(fromAnyRankingItem item: Any) -> Int? {
        let m = Mirror(reflecting: item)
        if let team = m.children.first(where: { $0.label == "team" })?.value as? Team {
            return team.id
        }
        if let tid = m.children.first(where: { $0.label == "team_id" })?.value as? Int { return tid }
        if let tid = m.children.first(where: { $0.label == "teamId" })?.value as? Int { return tid }
        if let tid = m.children.first(where: { $0.label == "team_id" })?.value as? Int32 { return Int(tid) }
        if let tid = m.children.first(where: { $0.label == "teamId" })?.value as? Int32 { return Int(tid) }
        return extractTeamId(fromMirror: m)
    }

    private static func extractRank(fromAnyRankingItem item: Any) -> Int? {
        let m = Mirror(reflecting: item)
        if let r = m.children.first(where: { $0.label == "rank" })?.value as? Int { return r }
        if let r = m.children.first(where: { $0.label == "ranking" })?.value as? Int { return r }
        if let r = m.children.first(where: { $0.label == "placement" })?.value as? Int { return r }
        if let r = m.children.first(where: { $0.label == "rank" })?.value as? Int32 { return Int(r) }
        if let r = m.children.first(where: { $0.label == "ranking" })?.value as? Int32 { return Int(r) }
        if let r = m.children.first(where: { $0.label == "placement" })?.value as? Int32 { return Int(r) }
        return extractRank(fromMirror: m)
    }

    private static func extractTeamId(fromMirror m: Mirror) -> Int? {
        for c in m.children {
            if c.label == "team", let team = c.value as? Team { return team.id }
            if c.label == "team_id", let v = c.value as? Int { return v }
            if c.label == "teamId", let v = c.value as? Int { return v }
            if c.label == "team_id", let v = c.value as? Int32 { return Int(v) }
            if c.label == "teamId", let v = c.value as? Int32 { return Int(v) }
        }
        return nil
    }

    private static func extractRank(fromMirror m: Mirror) -> Int? {
        for c in m.children {
            if c.label == "rank", let v = c.value as? Int { return v }
            if c.label == "ranking", let v = c.value as? Int { return v }
            if c.label == "placement", let v = c.value as? Int { return v }
            if c.label == "rank", let v = c.value as? Int32 { return Int(v) }
            if c.label == "ranking", let v = c.value as? Int32 { return Int(v) }
            if c.label == "placement", let v = c.value as? Int32 { return Int(v) }
        }
        return nil
    }
}

// MARK: - TEAM CARD

struct TeamNotes: View {

    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var settings: UserSettings

    let event: Event
    let match: Match
    let team: Team
    let allianceTeamIds: [Int]
    let teamsMap: [String: String]

    @Binding var matchNotes: [TeamMatchNote]

    @State private var noteText = ""
    @State private var auton = 0
    @State private var driver = 0
    @State private var overall = 0
    @State private var autonType: String = "none"
    @State private var awp: Bool = false

    @State private var noteObj: TeamMatchNote? = nil

    private var allianceColor: Color {
        (match.alliance_for(team: team) == .red) ? .red : .blue
    }

    private var eventRank: Int? { RuntimeRankLookup.eventRank(teamId: team.id, in: event) }
    private var skillsRank: Int? { RuntimeRankLookup.skillsRank(teamId: team.id, in: event) }

    private var teamMatchesAtEvent: [Match] {
        event.matches.values
            .flatMap { $0 }
            .filter { m in
                m.red_alliance.contains(where: { $0.id == team.id }) ||
                m.blue_alliance.contains(where: { $0.id == team.id })
            }
    }

    private var awpSuccessPercent: Int {
        let total = teamMatchesAtEvent.count
        guard total > 0 else { return 0 }

        var success = 0
        for m in teamMatchesAtEvent {
            if let n = matchNotes.first(where: { Int($0.team_id) == team.id && Int($0.match_id) == m.id }) {
                let parsed = NoteCodec.decode(n.note)
                if parsed.awp { success += 1 }
            }
        }
        return Int((Double(success) / Double(total)) * 100.0)
    }

    private var avgRatings: (a: Double?, d: Double?, o: Double?) {
        let eventMatchIdSet = Set(teamMatchesAtEvent.map { $0.id })

        let relevantNotes = matchNotes.filter {
            Int($0.team_id) == team.id && eventMatchIdSet.contains(Int($0.match_id))
        }

        func avg(_ key: (ParsedNoteData) -> Int) -> Double? {
            let vals = relevantNotes
                .map { NoteCodec.decode($0.note) }
                .map { key($0) }
                .filter { $0 > 0 }
            guard !vals.isEmpty else { return nil }
            return Double(vals.reduce(0, +)) / Double(vals.count)
        }

        return (avg { $0.auton }, avg { $0.driver }, avg { $0.overall })
    }

    private func setAllianceAWP(_ value: Bool) {
        for id in allianceTeamIds {
            if let existing = matchNotes.first(where: { Int($0.team_id) == id && Int($0.match_id) == match.id }) {
                var p = NoteCodec.decode(existing.note)
                p.awp = value
                existing.note = NoteCodec.encode(
                    auton: p.auton, driver: p.driver, overall: p.overall,
                    autonType: p.autonType, awp: p.awp,
                    noteText: p.noteText
                )
            } else {
                if let t = event.get_team(id: id) {
                    let n = dataController.createNewNote()
                    n.event_id = Int32(event.id)
                    n.match_id = Int32(match.id)
                    n.match_name = match.name
                    n.team_id = Int32(t.id)
                    n.team_number = t.number
                    n.team_name = t.name
                    n.note = NoteCodec.encode(
                        auton: 0, driver: 0, overall: 0,
                        autonType: "none", awp: value,
                        noteText: ""
                    )
                    matchNotes.append(n)
                }
            }
        }
        dataController.saveContext()
        awp = value
    }

    private func saveCurrent() {
        guard team.id != 0 else { return }

        let encoded = NoteCodec.encode(
            auton: auton,
            driver: driver,
            overall: overall,
            autonType: autonType,
            awp: awp,
            noteText: noteText
        )

        if let noteObj {
            noteObj.note = encoded
        } else {
            let n = dataController.createNewNote()
            n.event_id = Int32(event.id)
            n.match_id = Int32(match.id)
            n.match_name = match.name
            n.team_id = Int32(team.id)
            n.team_number = team.number
            n.team_name = team.name
            n.note = encoded
            noteObj = n
            matchNotes.append(n)
        }

        dataController.saveContext()
    }

    private func loadOrCreate() {
        if let existing = matchNotes.first(where: { Int($0.team_id) == team.id && Int($0.match_id) == match.id }) {
            noteObj = existing
            let parsed = NoteCodec.decode(existing.note)
            auton = parsed.auton
            driver = parsed.driver
            overall = parsed.overall
            autonType = parsed.autonType
            awp = parsed.awp
            noteText = parsed.noteText
        } else {
            noteObj = nil
            auton = 0; driver = 0; overall = 0
            autonType = "none"
            awp = false
            noteText = ""
        }
    }

    private func pill(_ title: String, _ value: Int?) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.70))
            Text(value == nil ? "—" : "#\(value!)")
                .font(.caption2)
                .bold()
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .glassCard(cornerRadius: 999)
    }

    private func ratingRow(_ title: String, _ b: Binding<Int>, avg: Double?) -> some View {
        HStack {
            Text(title)
                .font(.footnote)
                .foregroundColor(.white.opacity(0.85))
                .frame(width: 70, alignment: .leading)

            StarRatingView(rating: b)

            Spacer()

            Text(avg == nil ? "Avg —" : String(format: "Avg %.1f", avg!))
                .font(.caption2)
                .foregroundColor(.white.opacity(0.70))
        }
    }

    private func autonChip(_ label: String, key: String) -> some View {
        let selected = autonType == key
        return Text(label)
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                selected
                ? settings.buttonColor().opacity(0.25)
                : Color.white.opacity(0.10)
            )
            .foregroundColor(selected ? .white : .white.opacity(0.85))
            .cornerRadius(999)
            .onTapGesture {
                autonType = key
                saveCurrent()
            }
    }

    var body: some View {
        HStack(spacing: 0) {

            Rectangle()
                .fill(allianceColor)
                .frame(width: 6)

            VStack(alignment: .leading, spacing: 12) {

                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(team.number)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)

                        Text(team.name)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                            .lineLimit(1)

                        HStack(spacing: 10) {
                            pill("Event", eventRank)
                            pill("Skills", skillsRank)
                        }
                    }

                    Spacer()
                }

                Divider().overlay(Color.white.opacity(0.12))

                // Ratings
                VStack(spacing: 10) {
                    ratingRow("Auton", $auton, avg: avgRatings.a)
                        .onChange(of: auton) { _ in saveCurrent() }
                    ratingRow("Driver", $driver, avg: avgRatings.d)
                        .onChange(of: driver) { _ in saveCurrent() }
                    ratingRow("Overall", $overall, avg: avgRatings.o)
                        .onChange(of: overall) { _ in saveCurrent() }
                }

                // Auton details
                VStack(alignment: .leading, spacing: 10) {
                    Text("Auton")
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.70))

                    HStack(spacing: 8) {
                        autonChip("None", key: "none")
                        autonChip("Left", key: "left")
                        autonChip("Right", key: "right")
                        autonChip("Solo", key: "solo")
                        autonChip("Other", key: "other")
                    }
                    .minimumScaleFactor(0.8)
                    .lineLimit(1)

                    Toggle(isOn: Binding(
                        get: { awp },
                        set: { setAllianceAWP($0) }
                    )) {
                        Text("Got AWP (alliance)")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .tint(settings.buttonColor())

                    Text("AWP Success: \(awpSuccessPercent)% at this event")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.70))
                }

                // Notes
                TextField("Quick note…", text: $noteText, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(10)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(12)
                    .foregroundColor(.white)
                    .onChange(of: noteText) { _ in saveCurrent() }
            }
            .padding(14)
        }
        .glassCard(cornerRadius: 18)
        .onAppear { loadOrCreate() }
    }
}

// MARK: - MATCH NOTES PAGE (Transparent Background)

struct MatchNotes: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataController: SolarDataController

    let event: Event
    let match: Match

    @State private var matchNotes: [TeamMatchNote] = []

    private var localTeamsMap: [String: String] {
        var m: [String: String] = [:]
        for t in event.teams {
            m[String(t.id)] = t.number
        }
        return m
    }

    private func updateDataSource() {
        dataController.fetchNotes(event: event) {
            if case let .success(notes) = $0 {
                matchNotes = notes
            }
        }
    }

    private var scoreboard: some View {
        let status = match.completed() ? "FINAL" : "UPCOMING"
        let time = match.started ?? match.scheduled

        return VStack(spacing: 14) {

            VStack(spacing: 2) {
                Text("\(status) • \(match.name)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.80))

                if let time {
                    Text(time.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.70))
                }
            }

            HStack(spacing: 36) {
                scoreBlock(score: match.red_score, label: "RED", color: .red)

                Text("–")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(.white.opacity(0.75))

                scoreBlock(score: match.blue_score, label: "BLUE", color: .blue)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(match.red_alliance, id: \.id) {
                        Text($0.number)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.red)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    ForEach(match.blue_alliance, id: \.id) {
                        Text($0.number)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 22)
        .padding(.horizontal)
    }

    private func scoreBlock(score: Int, label: String, color: Color) -> some View {
        VStack {
            Text("\(score)")
                .font(.system(size: 44, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(color)
        }
    }

    var body: some View {
        ZStack {
            MatchNotesParallaxBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {

                    scoreboard

                    // red
                    ForEach(match.red_alliance.map(\.id), id: \.self) { id in
                        TeamNotes(
                            event: event,
                            match: match,
                            team: event.get_team(id: id) ?? Team(),
                            allianceTeamIds: match.red_alliance.map(\.id),
                            teamsMap: localTeamsMap,
                            matchNotes: $matchNotes
                        )
                        .padding(.horizontal)
                    }

                    // blue
                    ForEach(match.blue_alliance.map(\.id), id: \.self) { id in
                        TeamNotes(
                            event: event,
                            match: match,
                            team: event.get_team(id: id) ?? Team(),
                            allianceTeamIds: match.blue_alliance.map(\.id),
                            teamsMap: localTeamsMap,
                            matchNotes: $matchNotes
                        )
                        .padding(.horizontal)
                    }

                    Spacer().frame(height: 20)
                }
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
        }
        .onAppear { updateDataSource() }
        .onDisappear { dataController.deleteEmptyNotes() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(match.name)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundColor(settings.topBarContentColor())
            }
        }
        .toolbarBackground(settings.tabColor(), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
    }
}
