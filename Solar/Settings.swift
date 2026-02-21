//
//  Settings.swift
//  MetaScout
//
//  ✅ Clean Settings Redesign
//  ✅ Mountains background theme
//  ✅ Season/Division changes only apply after pressing Save
//  ✅ Removed Developer API Key section
//

import SwiftUI
import PhotosUI

// MARK: - Background

fileprivate struct MetaScoutSettingsBackground: View {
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
                        Color.black.opacity(0.20),
                        Color.black.opacity(0.30),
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

// MARK: - Card Styling

fileprivate extension View {
    func settingsCard(cornerRadius: CGFloat = 22) -> some View {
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

struct Settings: View {

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var favorites: FavoriteStorage
    @EnvironmentObject var dataController: SolarDataController
    @EnvironmentObject var navigation_bar_manager: NavigationBarManager

    // MARK: - Draft state (user edits here, NOT applied instantly)

    @State private var draftGradeLevel: String = UserSettings.getGradeLevel()
    @State private var draftSeasonID: Int = UserSettings.getSelectedSeasonID()
    @State private var draftThemeColor: Color = UserSettings().buttonColor()

    @State private var loadingSeasons = false

    // Alerts
    @State private var showSavedToast = false
    @State private var confirmClearTeams = false
    @State private var confirmClearEvents = false
    @State private var confirmClearNotes = false
    @State private var confirmRestart = false

    // MARK: - Season lists

    private var seasonIndex: Int {
        draftGradeLevel == "College" ? 1 : 0
    }

    private var seasonIDs: [Int] {
        guard API.season_id_map.indices.contains(seasonIndex) else { return [] }
        return Array(API.season_id_map[seasonIndex].keys).sorted(by: >)
    }

    private func seasonName(_ id: Int) -> String {
        API.season_id_map[seasonIndex][id] ?? "Unknown"
    }

    private func reloadSeasons() {
        loadingSeasons = true
        DispatchQueue.global(qos: .userInteractive).async {
            API.generate_season_id_map()
            DispatchQueue.main.async {
                loadingSeasons = false
                // keep draftSeasonID if it still exists
                if !seasonIDs.contains(draftSeasonID), let first = seasonIDs.first {
                    draftSeasonID = first
                }
            }
        }
    }

    // MARK: - Save Logic

    private var hasUnsavedChanges: Bool {
        draftGradeLevel != UserSettings.getGradeLevel()
        || draftSeasonID != UserSettings.getSelectedSeasonID()
        || draftThemeColor != settings.buttonColor()
    }

    private func applySettings() {
        // ✅ apply grade level + season ONLY on save
        settings.setGradeLevel(grade_level: draftGradeLevel)
        settings.setSelectedSeasonID(id: draftSeasonID)

        // ✅ apply theme color
        settings.setTopBarColor(color: draftThemeColor)
        settings.setButtonColor(color: draftThemeColor)

        // ✅ stop forcing white text everywhere
        // this makes your top bar text normal system label (black/white based on mode)
        settings.setTopBarContentColor(color: Color.primary)

        settings.updateUserDefaults(updateTopBarContentColor: true)

        // (Optional) refresh season map cache
        API.generate_season_id_map()

        showSavedToast = true
    }

    // MARK: - Layout helpers

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.white.opacity(0.70))
            .padding(.horizontal, 16)
    }

    // MARK: - UI

    var body: some View {
        ZStack {
            MetaScoutSettingsBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {

                    Spacer().frame(height: 10)

                    // ===== HEADER =====
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Settings")
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)

                        Text("Customize MetaScout and apply changes when ready.")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundColor(.white.opacity(0.70))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                    // ===== SAVE BAR =====
                    if hasUnsavedChanges {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.white.opacity(0.85))

                            Text("You have unsaved changes")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)

                            Spacer()

                            Button {
                                applySettings()
                                // some screens cache season data, a restart is the easiest guarantee
                                confirmRestart = true
                            } label: {
                                Text("Save & Apply")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 14)
                                    .background(Color.white.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                        .padding(14)
                        .settingsCard(cornerRadius: 22)
                        .padding(.horizontal, 16)
                    }

                    // ===== COMPETITION =====
                    
                    sectionTitle("Competition")

                    VStack(alignment: .leading, spacing: 14) {

                        // Grade level
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Division")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)

                            Picker("Level", selection: $draftGradeLevel) {
                                Text("V5RC MS").tag("Middle School")
                                Text("V5RC HS").tag("High School")
                                Text("VURC").tag("College")
                            }
                            .pickerStyle(.segmented)
                            .onChange(of: draftGradeLevel) { _ in
                                // reload available seasons for that grade
                                reloadSeasons()
                            }
                        }

                        Divider().opacity(0.25)

                        // Season picker
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Season")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)

                                Spacer()

                                if loadingSeasons {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Button("Reload") {
                                        reloadSeasons()
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.85))
                                }
                            }

                            if seasonIDs.isEmpty {
                                Text("No seasons loaded.")
                                    .font(.system(size: 13))
                                    .foregroundColor(.white.opacity(0.70))
                            } else {
                                Picker("Season", selection: $draftSeasonID) {
                                    ForEach(seasonIDs, id: \.self) { id in
                                        Text(seasonName(id)).tag(id)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(.white)
                            }
                        }
                    }
                    .padding(16)
                    .settingsCard()
                    .padding(.horizontal, 16)

                    // ===== BACKGROUND =====
                    sectionTitle("App Background")

                    VStack(alignment: .leading, spacing: 14) {

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Default Background")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)

                            Picker("Default Background", selection: $settings.selectedBackgroundAsset) {
                                Text("Mountains").tag("mountains")
                                Text("Desert").tag("desert")
                                Text("Ocean").tag("ocean")
                                Text("Space").tag("space")
                            }
                            .pickerStyle(.menu)
                            .tint(.white)

                            Text("Tip: if you choose a photo, it overrides this.")
                                .font(.system(size: 12, weight: .regular))
                                .foregroundColor(.white.opacity(0.65))
                        }

                        Divider().opacity(0.25)

                        PhotosPicker(
                            selection: $settings.backgroundPhotoItem,
                            matching: .images,
                            photoLibrary: .shared()
                        ) {
                            HStack(spacing: 10) {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .foregroundColor(.white.opacity(0.85))
                                Text(settings.backgroundUIImage == nil ? "Choose Photo Background" : "Change Photo Background")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.white.opacity(0.55))
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }

                        if settings.backgroundUIImage != nil {
                            Button(role: .destructive) {
                                settings.resetBackgroundToDefault()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "trash")
                                    Text("Remove Photo Background")
                                    Spacer()
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(14)
                                .background(Color.white.opacity(0.10))
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                        }
                    }
                    .padding(16)
                    .settingsCard()
                    .padding(.horizontal, 16)

                    // ===== APPEARANCE =====
                    sectionTitle("Appearance")

                    VStack(alignment: .leading, spacing: 12) {

                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Theme Color")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)

                                Text("Affects buttons + accents")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.65))
                            }

                            Spacer()

                            ColorPicker("", selection: $draftThemeColor)
                                .labelsHidden()
                        }
                    }
                    .padding(16)
                    .settingsCard()
                    .padding(.horizontal, 16)

                    // ===== DATA =====
                    sectionTitle("Data")

                    VStack(spacing: 10) {

                        Button(role: .destructive) {
                            confirmClearTeams = true
                        } label: {
                            HStack {
                                Image(systemName: "star.slash")
                                Text("Clear Favorite Teams")
                                Spacer()
                            }
                            .foregroundColor(.white)
                            .font(.system(size: 14, weight: .semibold))
                            .padding(14)
                            .background(Color.white.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .confirmationDialog("Clear ALL favorite teams?", isPresented: $confirmClearTeams) {
                            Button("Clear", role: .destructive) {
                                defaults.set([], forKey: "favorite_teams")
                                favorites.favorite_teams = []
                            }
                        }

                        Button(role: .destructive) {
                            confirmClearEvents = true
                        } label: {
                            HStack {
                                Image(systemName: "calendar.badge.minus")
                                Text("Clear Favorite Events")
                                Spacer()
                            }
                            .foregroundColor(.white)
                            .font(.system(size: 14, weight: .semibold))
                            .padding(14)
                            .background(Color.white.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .confirmationDialog("Clear ALL favorite events?", isPresented: $confirmClearEvents) {
                            Button("Clear", role: .destructive) {
                                defaults.set([], forKey: "favorite_events")
                                favorites.favorite_events = []
                            }
                        }

                        Button(role: .destructive) {
                            confirmClearNotes = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Clear Match Notes")
                                Spacer()
                            }
                            .foregroundColor(.white)
                            .font(.system(size: 14, weight: .semibold))
                            .padding(14)
                            .background(Color.white.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .confirmationDialog("Clear ALL match notes?", isPresented: $confirmClearNotes) {
                            Button("Clear", role: .destructive) {
                                dataController.deleteAllNotes()
                            }
                        }
                    }
                    .padding(16)
                    .settingsCard()
                    .padding(.horizontal, 16)

                    // ===== FOOTER =====
                    VStack(spacing: 6) {
                        Text("MetaScout")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))

                        Text("98601Y Atlantis")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.65))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)

                    Spacer().frame(height: 24)
                }
                .padding(.top, 10)
            }
        }
        .onAppear {
            navigation_bar_manager.title = "Settings"

            // load current values into draft
            draftGradeLevel = UserSettings.getGradeLevel()
            draftSeasonID = UserSettings.getSelectedSeasonID()
            draftThemeColor = settings.buttonColor()

            // make sure seasons exist
            if seasonIDs.isEmpty {
                reloadSeasons()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Settings")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundColor(.primary) // ✅ matches your new transparent nav style
            }

            // optional tiny save button in top right
            if hasUnsavedChanges {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        applySettings()
                        confirmRestart = true
                    }
                    .font(.system(size: 14, weight: .semibold))
                }
            }
        }
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(settings.buttonColor())
        .alert("Settings saved", isPresented: $showSavedToast) {
            Button("OK", role: .cancel) { }
        }
        .confirmationDialog(
            "Some pages cache season/division data. Restart MetaScout for guaranteed refresh?",
            isPresented: $confirmRestart
        ) {
            Button("Restart Now", role: .destructive) {
                exit(0)
            }
            Button("Later", role: .cancel) { }
        }
    }
}

struct Settings_Previews: PreviewProvider {
    static var previews: some View {
        Settings()
    }
}
