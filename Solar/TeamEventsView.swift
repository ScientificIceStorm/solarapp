//
//  TeamEventsView.swift
//  MetaScout
//
//  ✅ New UI:
//  - Background image
//  - Upcoming + Past event lists
//  - Transparent glass cards (no ugly List)
//

import SwiftUI

// MARK: - Glass helpers

fileprivate extension View {
    func metaClearCard(cornerRadius: CGFloat = 22) -> some View {
        self
            .background(Color.clear) // ✅ truly transparent
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
    }
}



fileprivate struct TeamEventCardRow: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController

    let event: Event
    let team: Team?

    private func locationString() -> String {
        [event.city, event.region, event.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
            .replacingOccurrences(of: "United States", with: "USA")
    }

    private func eventDateText() -> String {
        guard let d = event.start else { return "—" }
        let df = DateFormatter()
        df.dateStyle = .medium
        return df.string(from: d)
    }

    var body: some View {

        NavigationLink {
            EventView(event: event, team: team)
                .environmentObject(wcSession)
                .environmentObject(favorites)
                .environmentObject(settings)
                .environmentObject(dataController)
        } label: {

            ZStack(alignment: .bottomLeading) {

                // 🔥 Satellite Banner
                EventBannerView(event: event, height: 160, cornerRadius: 22)

                // Gradient overlay for readability
                LinearGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(0.75)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                )

                // Text overlay
                VStack(alignment: .leading, spacing: 6) {

                    Text(event.name.isEmpty ? "Event" : event.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)

                    Text(locationString())
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(1)

                    HStack {

                        Text(eventDateText())
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.85))

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white.opacity(0.9))
                    }
                }
                .padding(16)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Model

final class TeamEventsModel: ObservableObject {
    @Published var team: Team? = nil
    @Published var events: [Event] = []
    @Published var loading: Bool = true

    func fetch(teamNumber: String) {
        loading = true

        DispatchQueue.global(qos: .userInteractive).async {
            let t = Team(number: teamNumber)
            t.fetch_events()

            let evs = t.events

            DispatchQueue.main.async {
                self.team = t
                self.events = evs
                self.loading = false
            }
        }
    }
}

// MARK: - Team Events View (Upcoming + Past)

struct TeamEventsView: View {

    @EnvironmentObject var wcSession: WatchSession
    @EnvironmentObject var settings: UserSettings

    @StateObject private var model = TeamEventsModel()

    let team_number: String?

    private var validTeamNumber: String {
        (team_number ?? "").uppercased()
    }

    private var upcomingEvents: [Event] {
        let now = Calendar.current.startOfDay(for: Date())
        return model.events
            .filter { $0.start != nil }
            .filter { ($0.start ?? .distantPast) >= now }
            .sorted(by: { ($0.start ?? .distantFuture) < ($1.start ?? .distantFuture) })
    }

    private var pastEvents: [Event] {
        let now = Calendar.current.startOfDay(for: Date())
        return model.events
            .filter { $0.start != nil }
            .filter { ($0.start ?? .distantFuture) < now }
            .sorted(by: { ($0.start ?? .distantPast) > ($1.start ?? .distantPast) })
    }

    private func sectionHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(.white)

            Text(subtitle)
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(.white.opacity(0.70))
        }
        .padding(.horizontal)
    }

    var body: some View {
        ZStack {
            MetaScoutMountainsBackground()
                .environmentObject(settings)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {

                    Spacer().frame(height: 6)

                    if model.loading {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else if model.events.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundColor(.white.opacity(0.85))

                            Text("No events found.")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)

                            Text("Try a different season, or check the team number.")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.70))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 50)
                    } else {

                        // UPCOMING
                        sectionHeader(
                            "Upcoming Events",
                            subtitle: "\(upcomingEvents.count) upcoming"
                        )

                        if upcomingEvents.isEmpty {
                            Text("No upcoming events scheduled.")
                                .font(.system(size: 13, weight: .regular))
                                .foregroundColor(.white.opacity(0.70))
                                .padding(.horizontal)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(upcomingEvents, id: \.sku) { ev in
                                    TeamEventCardRow(event: ev, team: model.team)
                                        .environmentObject(wcSession)
                                        .environmentObject(settings)
                                }
                            }
                            .padding(.horizontal)
                        }

                        // PAST
                        sectionHeader(
                            "Past Events",
                            subtitle: "\(pastEvents.count) past"
                        )

                        if pastEvents.isEmpty {
                            Text("No past events found.")
                                .font(.system(size: 13, weight: .regular))
                                .foregroundColor(.white.opacity(0.70))
                                .padding(.horizontal)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(pastEvents, id: \.sku) { ev in
                                    TeamEventCardRow(event: ev, team: model.team)
                                        .environmentObject(wcSession)
                                        .environmentObject(settings)
                                }
                            }
                            .padding(.horizontal)
                        }

                        Spacer().frame(height: 22)
                    }
                }
                .padding(.bottom, 30)
            }
        }
        .task {
            guard !validTeamNumber.isEmpty else { return }
            model.fetch(teamNumber: validTeamNumber)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

