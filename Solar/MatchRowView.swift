import SwiftUI
import Foundation

struct MatchRowView: View {

    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var settings: UserSettings

    @Binding var event: Event
    @Binding var matches: [Match]
    @Binding var teams_map: [String: String]
    @Binding var predictions: Bool
    @Binding var matchString: String
    @Binding var team: Team

    // MARK: - Helpers

    private func isPredicted(_ match: Match) -> Bool {
        match.predicted && predictions
    }

    private func winnerAlliance(for match: Match) -> Alliance? {
        if match.completed() { return match.winning_alliance() }
        if isPredicted(match) { return try? match.predicted_winning_alliance() }
        return nil
    }

    private func selectedTeamWon(_ match: Match) -> Bool? {
        guard team.id != 0 else { return nil }
        guard let winner = winnerAlliance(for: match) else { return nil }
        return match.alliance_for(team: team) == winner
    }

    private func isSelected(_ id: Substring) -> Bool {
        Int(id) == team.id && team.id != 0
    }

    private func teamText(_ number: String, color: Color, selected: Bool) -> some View {
        Text(number)
            .font(.system(size: 16, weight: selected ? .bold : .medium))
            .foregroundColor(color)
            .underline(selected)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
    }

    // MARK: - Score (revert to “old” readable)

    @ViewBuilder
    private func scoreView(match: Match, winner: Alliance?) -> some View {
        if match.completed() || isPredicted(match) {

            let redScore = (isPredicted(match) ? match.predicted_red_score : match.red_score)
            let blueScore = (isPredicted(match) ? match.predicted_blue_score : match.blue_score)

            HStack(spacing: 10) {

                Text("\(redScore)")
                    .foregroundColor(.red)
                    .font(.system(size: 22, weight: .bold))
                    .opacity(winner == .blue ? 0.45 : 1)

                Text("-")
                    .foregroundColor(.secondary)
                    .font(.system(size: 16, weight: .semibold))

                Text("\(blueScore)")
                    .foregroundColor(.blue)
                    .font(.system(size: 22, weight: .bold))
                    .opacity(winner == .red ? 0.45 : 1)
            }
            .opacity(isPredicted(match) ? 0.7 : 1)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(minWidth: 110, alignment: .center) // prevents score clipping

        } else {

            Text(match.field)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(minWidth: 110, alignment: .center)
        }
    }

    // MARK: - Body

    var body: some View {

        let split = matchString.split(separator: "&&")
        let match = matches[Int(split[0]) ?? 0]

        let winner = winnerAlliance(for: match)
        let selectedResult = selectedTeamWon(match)

        NavigationLink(
            destination: MatchNotes(event: event, match: match)
                .environmentObject(settings)
                .environmentObject(dataController)
        ) {

            // FULL-WIDTH ROW (NO CARD)
            ZStack(alignment: .leading) {

                // Big Q watermark (kept, but moved slightly left + softer)
                Text(split[1])
                    .font(.system(size: 62, weight: .heavy))
                    .foregroundColor(.primary.opacity(0.06))
                    .offset(x: 18, y: -10)

                HStack(spacing: 12) {

                    // LEFT block: Red teams
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach([2,3], id: \.self) { idx in
                            if let name = teams_map[String(split[idx])], !name.isEmpty {
                                teamText(name, color: .red, selected: isSelected(split[idx]))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // CENTER: Score (old readable style)
                    scoreView(match: match, winner: winner)

                    // RIGHT block: Blue teams + chevron
                    VStack(alignment: .trailing, spacing: 4) {
                        ForEach([4,5], id: \.self) { idx in
                            if let name = teams_map[String(split[idx])], !name.isEmpty {
                                teamText(name, color: .blue, selected: isSelected(split[idx]))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.vertical, 18)
                .padding(.leading, 18)
                .padding(.trailing, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.clear)
            .contentShape(Rectangle()) // full row tap area
            .overlay(alignment: .leading) {
                // RESULT BAR FLUSH TO THE VERY LEFT EDGE
                Rectangle()
                    .fill(
                        selectedResult == nil
                        ? Color.clear
                        : (selectedResult! ? .green : .red)
                    )
                    .frame(width: 6)
            }
        }
        .buttonStyle(.plain)

        // IMPORTANT: no horizontal padding here = edge-to-edge
        .padding(.vertical, 4)
    }
}
