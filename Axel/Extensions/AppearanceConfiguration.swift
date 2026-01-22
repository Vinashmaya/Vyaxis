//
//  AppearanceConfiguration.swift
//  Vyaxis
//
//  Configure global UI appearance with brand fonts
//

import SwiftUI
import UIKit

/// Configure navigation bar appearance with brand fonts
struct AppearanceConfiguration {
    
    /// Call this in the App init to apply brand styling globally
    static func configure() {
        // Debug: Print available fonts
        #if DEBUG
        printAvailableFonts()
        #endif
        
        configureNavigationBar()
        configureTabBar()
    }
    
    #if DEBUG
    private static func printAvailableFonts() {
        print("🔤 Searching for Integral CF fonts...")
        for family in UIFont.familyNames.sorted() {
            if family.lowercased().contains("integral") {
                print("  📍 Found: \(family)")
                for name in UIFont.fontNames(forFamilyName: family) {
                    print("     → \(name)")
                }
            }
        }
    }
    #endif
    
    private static func configureNavigationBar() {
        // Use licensed Integral CF Bold font
        let titleFont: UIFont
        let largeTitleFont: UIFont
        
        if let customFont = UIFont(name: "IntegralCF-Bold", size: 17) {
            titleFont = customFont
            print("✅ Using IntegralCF-Bold for navigation titles")
        } else {
            titleFont = UIFont.boldSystemFont(ofSize: 17)
            print("⚠️ IntegralCF-Bold not found, using system font")
        }
        
        if let customLargeFont = UIFont(name: "IntegralCF-Bold", size: 34) {
            largeTitleFont = customLargeFont
        } else {
            largeTitleFont = UIFont.boldSystemFont(ofSize: 34)
        }
        
        // Standard appearance
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.titleTextAttributes = [
            .font: titleFont,
            .foregroundColor: UIColor.label
        ]
        appearance.largeTitleTextAttributes = [
            .font: largeTitleFont,
            .foregroundColor: UIColor.label
        ]
        
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
    }
    
    private static func configureTabBar() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}
