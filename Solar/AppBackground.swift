//
//  AppBackground.swift
//  MetaScout
//
//  Created by Albert Zhang on 1/18/26.
//

import SwiftUI

enum AppBackground: String, CaseIterable, Identifiable {
    case mountains
    case desert
    case lake
    case city
    case space

    var id: String { rawValue }

    var assetName: String { rawValue }

    var displayName: String {
        switch self {
        case .mountains: return "Mountains"
        case .desert: return "Desert"
        case .lake: return "Lake"
        case .city: return "City"
        case .space: return "Space"
        }
    }
}

final class AppBackgroundManager: ObservableObject {

    @Published var selected: AppBackground {
        didSet { UserDefaults.standard.set(selected.rawValue, forKey: "app_background") }
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: "app_background") ?? AppBackground.mountains.rawValue
        self.selected = AppBackground(rawValue: saved) ?? .mountains
    }
}
