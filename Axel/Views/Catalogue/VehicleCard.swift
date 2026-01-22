//
//  VehicleCard.swift
//  Vyaxis
//
//  List row card for vehicle catalogue display
//

import SwiftUI

struct VehicleCard: View {
    let vehicle: Vehicle
    
    var body: some View {
        HStack(spacing: 12) {
            // Vehicle image
            AsyncImage(url: URL(string: vehicle.imageUrl ?? "")) { phase in
                switch phase {
                case .empty:
                    placeholderImage
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure:
                    placeholderImage
                @unknown default:
                    placeholderImage
                }
            }
            .frame(width: 90, height: 60)
            .background(Color(.systemGray5))
            .cornerRadius(8)
            .clipped()
            
            // Vehicle info
            VStack(alignment: .leading, spacing: 4) {
                Text(vehicle.displayName)
                    .font(.headline)
                    .lineLimit(1)
                
                if let trim = vehicle.trim, !trim.isEmpty {
                    Text(trim)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                HStack(spacing: 8) {
                    // Make badge
                    Text(vehicle.make)
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(makeColor.opacity(0.2))
                        .foregroundColor(makeColor)
                        .cornerRadius(4)
                    
                    // Body style
                    if let bodyStyle = vehicle.bodyStyle {
                        Text(bodyStyle)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // MSRP
                    if let msrp = vehicle.formattedMsrp {
                        Text(msrp)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(Color(hex: "10b981"))
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private var placeholderImage: some View {
        ZStack {
            Color(.systemGray5)
            Image(systemName: "car")
                .foregroundColor(.secondary)
        }
    }
    
    private var makeColor: Color {
        switch vehicle.make.lowercased() {
        case "chrysler":
            return Color(hex: "0369a1")
        case "dodge":
            return Color(hex: "dc2626")
        case "jeep":
            return Color(hex: "15803d")
        case "ram":
            return Color(hex: "334155")
        default:
            return Color(hex: "6366f1")
        }
    }
}

#Preview {
    List {
        VehicleCard(vehicle: Vehicle(
            id: "1",
            year: 2024,
            make: "Jeep",
            model: "Wrangler",
            trim: "Rubicon 4xe",
            bodyStyle: "SUV",
            engineName: "2.0L Turbo",
            horsepower: 375,
            torque: 470,
            transmission: "8-Speed Auto",
            drivetrain: "4WD",
            towingMaxLbs: 3500,
            payloadMaxLbs: 1000,
            fuelEconomyCity: 21,
            fuelEconomyHighway: 29,
            fuelEconomyCombined: 23,
            zeroToSixtyTime: 6.0,
            groundClearance: 10.8,
            cargoCubicFeet: 31.7,
            keyFeatures: "Plug-in hybrid, removable top",
            salesTip: nil,
            competitiveAdvantage: nil,
            imageUrl: nil,
            msrp: 62995
        ))
        
        VehicleCard(vehicle: Vehicle(
            id: "2",
            year: 2024,
            make: "Ram",
            model: "1500",
            trim: "Limited",
            bodyStyle: "Truck",
            engineName: "5.7L V8",
            horsepower: 395,
            torque: 410,
            transmission: "8-Speed Auto",
            drivetrain: "4WD",
            towingMaxLbs: 12750,
            payloadMaxLbs: 2300,
            fuelEconomyCity: 15,
            fuelEconomyHighway: 22,
            fuelEconomyCombined: 18,
            zeroToSixtyTime: 6.4,
            groundClearance: 9.3,
            cargoCubicFeet: 61.5,
            keyFeatures: nil,
            salesTip: nil,
            competitiveAdvantage: nil,
            imageUrl: nil,
            msrp: 78995
        ))
    }
    .listStyle(.plain)
}
