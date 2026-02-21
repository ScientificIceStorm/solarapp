
import SwiftUI

// MARK: - Excellence Eligible Teams

struct ExcellenceEligibleTeams: View {

    var event: Event
    let middleSchool: Bool
    let excellenceOffered: Bool
    let middleSchoolExcellenceOffered: Bool

    @State private var eligible_teams = [Team]()
    @State private var showLoading = true

    func generate_location(team: Team) -> String {
        [team.city, team.region, team.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    func levelFilter(rankings: [Any]) -> [Any] {
        guard middleSchoolExcellenceOffered else { return rankings }

        var output = [Any]()
        for ranking in rankings {
            if let ranking = ranking as? TeamRanking,
               let t = event.get_team(id: ranking.team.id) {
                if middleSchool ? t.grade == "Middle School" : t.grade != "Middle School" {
                    output.append(ranking)
                }
            }

            if let ranking = ranking as? TeamSkillsRanking,
               let t = event.get_team(id: ranking.team.id) {
                if middleSchool ? t.grade == "Middle School" : t.grade != "Middle School" {
                    output.append(ranking)
                }
            }
        }
        return output
    }

    func fetch_info() {
        DispatchQueue.global(qos: .userInteractive).async {

            var total_teams = 0

            for div in event.divisions {
                event.fetch_rankings(division: div)
                total_teams += levelFilter(rankings: event.rankings[div] ?? [TeamRanking]()).count
                sleep(1)
            }

            let THRESHOLD = 0.4

            // skills rankings (already fetched before opening this in parent)
            let skills_rankings = levelFilter(rankings: event.skills_rankings) as? [TeamSkillsRanking] ?? []

            let auton_skills_rankings = skills_rankings
                .filter { $0.programming_score != 0 }
                .sorted { $0.programming_score > $1.programming_score }

            let skills_cutoff = Int(round(Double(total_teams) * THRESHOLD))
            let auton_cutoff  = Int(round(Double(total_teams) * THRESHOLD))

            let skills_rankings_teams = Array(skills_rankings.prefix(skills_cutoff)).map { $0.team }
            let auton_skills_teams = Array(auton_skills_rankings.prefix(auton_cutoff)).map { $0.team }

            var rankings_teams = [Team]()

            for div in event.divisions {
                let raw = event.rankings[div] ?? [TeamRanking]()
                if raw.isEmpty { continue }

                let filtered = levelFilter(rankings: raw) as? [TeamRanking] ?? []
                let ranking_cutoff = Int(round(Double(filtered.count) * THRESHOLD))

                // Their code used reversed() to treat rank #1 as “top”
                // Keep that behavior but make it safe.
                rankings_teams += Array(filtered.reversed().prefix(ranking_cutoff)).map { $0.team }
            }

            var eligible = [Team]()
            for team in event.teams {
                if rankings_teams.contains(where: { $0.id == team.id }) &&
                    skills_rankings_teams.contains(where: { $0.id == team.id }) &&
                    auton_skills_teams.contains(where: { $0.id == team.id }) {
                    eligible.append(team)
                }
            }

            DispatchQueue.main.async {
                self.eligible_teams = eligible
                self.showLoading = false
            }
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Excellence Eligibility")
                .font(.title2)
                .bold()
                .padding(.top, 8)

            VStack(alignment: .leading, spacing: 10) {
                Text("Requirements:")
                    .font(.headline)

                BulletList(
                    listItems: [
                        "Top 40% in qualifier rankings",
                        "Top 40% in skills rankings",
                        "Top 40% in autonomous skills rankings"
                    ],
                    listItemSpacing: 10
                )

                Text("Eligible teams:")
                    .font(.headline)
            }
            .padding(.horizontal)

            if showLoading {
                Spacer()
                ProgressView()
                    .onAppear { fetch_info() }
                Spacer()
            } else if eligible_teams.isEmpty {
                Spacer()
                Text("No eligible teams")
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                List(eligible_teams, id: \.id) { team in
                    HStack {
                        Text(team.number)
                            .font(.system(size: 18))
                            .frame(width: 90, alignment: .leading)
                            .bold()

                        VStack(alignment: .leading, spacing: 2) {
                            Text(team.name)
                                .lineLimit(1)
                            Text(generate_location(team: team))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(.bottom, 8)
    }
}

// MARK: - Event Division Awards

struct EventDivisionAwards: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage

    @State var event: Event
    @State var division: Division

    @State private var showLoading = true
    @State private var showingExcellenceEligibility = false
    @State private var showingMiddleSchoolExcellenceEligibility = false
    @State private var excellenceOffered = false
    @State private var middleSchoolExcellenceOffered = false

    func fetch_awards() {
        DispatchQueue.global(qos: .userInteractive).async {
            event.fetch_awards(division: division)
            event.fetch_rankings(division: division)
            event.fetch_skills_rankings()
            DispatchQueue.main.async {
                self.showLoading = false
            }
        }
    }

    var body: some View {
        VStack {
            if showLoading {
                ProgressView().padding()
                Spacer()
            } else if (event.awards[division] ?? [DivisionalAward]()).isEmpty {
                NoData()
            } else {
                List(event.awards[division]!, id: \.self) { award in
                    VStack(alignment: .leading, spacing: 6) {

                        HStack {
                            Text(award.title)
                                .font(.headline)

                            Spacer()

                            if !award.qualifications.isEmpty {
                                Menu {
                                    Text("Qualifies for:")
                                    ForEach(award.qualifications, id: \.self) { qual in
                                        Text(qual)
                                    }
                                } label: {
                                    Image(systemName: "globe.americas")
                                }
                            }
                        }

                        if award.teams.isEmpty &&
                            award.title.contains("Excellence") &&
                            !(event.rankings[division] ?? [TeamRanking]()).isEmpty &&
                            !event.skills_rankings.isEmpty {

                            Button("Show eligible teams") {
                                if award.title.contains("Middle") {
                                    showingMiddleSchoolExcellenceEligibility = true
                                    showingExcellenceEligibility = true
                                    middleSchoolExcellenceOffered = true
                                } else {
                                    showingMiddleSchoolExcellenceEligibility = false
                                    showingExcellenceEligibility = true
                                    excellenceOffered = true
                                }
                            }
                            .font(.system(size: 14))
                            .padding(.top, 4)

                        } else if !award.teams.isEmpty {

                            ForEach(award.teams, id: \.self) { team in
                                HStack {
                                    Text(team.number)
                                        .frame(width: 70, alignment: .leading)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.secondary)

                                    Text(team.name)
                                        .font(.system(size: 14))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .sheet(isPresented: $showingExcellenceEligibility) {
                    ExcellenceEligibleTeams(
                        event: event,
                        middleSchool: showingMiddleSchoolExcellenceEligibility,
                        excellenceOffered: excellenceOffered,
                        middleSchoolExcellenceOffered: middleSchoolExcellenceOffered
                    )
                }
            }
        }
        .task { fetch_awards() }
        // ✅ This replaces NavigationBarManager safely
        .navigationTitle("\(division.name) Awards")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Preview

struct EventDivisionAwards_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            EventDivisionAwards(event: Event(), division: Division())
        }
    }
}
