//
//  ThemeManager.swift
//  Axel
//
//  Manages application-wide appearance settings
//

import SwiftUI
import Combine

enum AppTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    
    var id: String { rawValue }
    
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

class ThemeManager: ObservableObject {
    @AppStorage("appTheme") var currentTheme: AppTheme = .system {
        didSet {
            objectWillChange.send()
        }
    }
    
    static let shared = ThemeManager()
    
    private init() {}
}
