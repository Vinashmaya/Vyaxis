//
//  Vehicle.swift
//  Vyaxis
//
//  Comprehensive data model for CDJR vehicle catalogue entries
//

import Foundation

// MARK: - Main Vehicle Model

struct Vehicle: Identifiable, Codable {
    let id: String
    
    // Identity
    let year: Int
    let make: String
    let model: String
    let trim: String?
    let bodyStyle: String?
    
    // Powertrain
    let engineName: String?
    let horsepower: Int?
    let torque: Int?
    let transmission: String?
    let drivetrain: String?
    
    // Capabilities
    let towingMaxLbs: Int?
    let payloadMaxLbs: Int?
    let fuelEconomyCity: Int?
    let fuelEconomyHighway: Int?
    let fuelEconomyCombined: Int?
    let zeroToSixtyTime: Double?
    let groundClearance: Double?
    let cargoCubicFeet: Double?
    
    // Notes
    let keyFeatures: String?
    let salesTip: String?
    let competitiveAdvantage: String?
    
    // Media
    let imageUrl: String?
    
    // Pricing
    let msrp: Double?
    
    // MARK: - Computed Properties
    
    var displayName: String {
        "\(year) \(make) \(model)"
    }
    
    var fullDisplayName: String {
        if let trim = trim, !trim.isEmpty {
            return "\(year) \(make) \(model) \(trim)"
        }
        return displayName
    }
    
    var formattedMsrp: String? {
        guard let msrp = msrp else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: msrp))
    }
    
    var formattedTowing: String? {
        guard let towing = towingMaxLbs else { return nil }
        return "\(towing.formatted()) lbs"
    }
    
    var formattedPayload: String? {
        guard let payload = payloadMaxLbs else { return nil }
        return "\(payload.formatted()) lbs"
    }
    
    var formattedFuelEconomy: String? {
        if let city = fuelEconomyCity, let highway = fuelEconomyHighway {
            return "\(city) city / \(highway) hwy mpg"
        } else if let combined = fuelEconomyCombined {
            return "\(combined) mpg combined"
        }
        return nil
    }
    
    var formattedPower: String? {
        var parts: [String] = []
        if let hp = horsepower { parts.append("\(hp) hp") }
        if let tq = torque { parts.append("\(tq) lb-ft") }
        return parts.isEmpty ? nil : parts.joined(separator: " / ")
    }
}

// MARK: - Make Enum (CDJR brands)

enum VehicleMake: String, CaseIterable {
    case chrysler = "Chrysler"
    case dodge = "Dodge"
    case jeep = "Jeep"
    case ram = "Ram"
    
    var displayName: String { rawValue }
    
    var brandColor: String {
        switch self {
        case .chrysler: return "0066CC" // Blue
        case .dodge: return "CC0000"    // Red
        case .jeep: return "4A7C23"     // Green
        case .ram: return "CC6600"      // Orange
        }
    }
}
