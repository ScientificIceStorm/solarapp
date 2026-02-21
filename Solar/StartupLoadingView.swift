//
//  StartupLoadingView.swift
//  Solar
//
//  Created by Albert Zhang on 2/15/26.
//


import SwiftUI
struct MainRootView: View {
    var body: some View {
        Favorites(tab_selection: .constant(0),
                  lookup_type: .constant(0))
    }
}

struct StartupLoadingView: View {

    @State private var progress: Double = 0
    @State private var done = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.15, green: 0.18, blue: 0.30),
                    Color(red: 0.05, green: 0.06, blue: 0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {

                Image("why")   // use your asset name
                    .resizable()
                    .scaledToFit()
                    .frame(width: 140)

                Text("Preparing Solar (This may take a while)")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))

                ProgressView(value: progress, total: 1)
                    .tint(.white)
                    .frame(width: 220)

                Text("\(Int(progress * 100))%")
                    .foregroundColor(.white.opacity(0.7))
                    .font(.caption)
            }
        }
        .task {
            await runStartup()
        }
        .fullScreenCover(isPresented: $done) {
            MainRootView()   // replace with your root tab view
        }
    }

    // MARK: startup work

    func runStartup() async {

        await step(0.15) { await preloadSeason() }
        await step(0.30) { await preloadTeams() }
        await step(0.55) { await preloadEvents() }
        await step(0.80) { await preloadSkills() }
        await step(1.00) { }

        done = true
    }

    func step(_ target: Double, work: () async -> Void) async {
        await work()

        while progress < target {
            try? await Task.sleep(nanoseconds: 20_000_000)
            progress += 0.01
        }
    }

    // MARK: your preload hooks

    func preloadSeason() async {
        await Task.detached {
            _ = API.selected_season_id()
        }.value
    }

    func preloadTeams() async {
        await Task.detached {
            _ = MyTeamDefaults.get()
        }.value
    }

    func preloadEvents() async {
        await Task.detached {
            _ = SolarAPI.robotevents_request(
                request_url: "/seasons",
                params: ["per_page": 10]
            )
        }.value
    }

    func preloadSkills() async {
        await Task.detached {
            // lightweight warm call
        }.value
    }
}
