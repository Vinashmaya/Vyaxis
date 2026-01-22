//
//  VehicleDetailView.swift
//  Vyaxis
//
//  Comprehensive vehicle detail view with tabbed sections
//

import SwiftUI

struct VehicleDetailView: View {
    let vehicle: Vehicle
    @State private var selectedTab = 0
    
    private let tabs = ["Overview", "Powertrain", "Capabilities", "Sales"]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Hero Section
                heroSection
                
                // Title Section
                titleSection
                
                // Tab Picker
                tabPicker
                
                // Tab Content
                tabContent
                    .padding(.top, 20)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Hero Section
    
    private var heroSection: some View {
        ZStack {
            // Brand gradient background
            LinearGradient(
                colors: [makeColor.opacity(0.4), makeColor.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            if let imageUrl = vehicle.imageUrl, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    case .failure:
                        placeholderImage
                    case .empty:
                        ProgressView()
                            .scaleEffect(1.5)
                    @unknown default:
                        placeholderImage
                    }
                }
            } else {
                placeholderImage
            }
        }
        .frame(height: 240)
    }
    
    private var placeholderImage: some View {
        VStack(spacing: 12) {
            Image(systemName: vehicleIcon)
                .font(.system(size: 72))
                .foregroundColor(makeColor)
            Text(vehicle.make.uppercased())
                .font(.vyaxisDemiBold(size: 14))
                .foregroundColor(makeColor.opacity(0.8))
        }
    }
    
    private var vehicleIcon: String {
        switch vehicle.bodyStyle?.lowercased() {
        case "truck", "pickup": return "truck.pickup"
        case "suv": return "suv.side"
        case "van", "minivan": return "bus"
        default: return "car.side"
        }
    }
    
    private var makeColor: Color {
        switch vehicle.make.lowercased() {
        case "chrysler": return Color(red: 0, green: 0.4, blue: 0.8)
        case "dodge": return Color(red: 0.8, green: 0, blue: 0)
        case "jeep": return Color(red: 0.29, green: 0.49, blue: 0.14)
        case "ram": return Color(red: 0.8, green: 0.4, blue: 0)
        default: return .gray
        }
    }
    
    // MARK: - Title Section
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Make badge
            HStack {
                Text(vehicle.make.uppercased())
                    .font(.vyaxisDemiBold(size: 12))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(makeColor)
                    .cornerRadius(4)
                
                if let bodyStyle = vehicle.bodyStyle {
                    Text(bodyStyle.capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.tertiarySystemFill))
                        .cornerRadius(4)
                }
                
                Spacer()
            }
            
            // Vehicle name
            Text(vehicle.fullDisplayName)
                .font(.vyaxisBrand(size: 26))
                .foregroundColor(.primary)
            
            // Price and key spec
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                if let msrp = vehicle.formattedMsrp {
                    Text(msrp)
                        .font(.vyaxisDemiBold(size: 22))
                        .foregroundColor(makeColor)
                }
                
                if let power = vehicle.formattedPower {
                    Text(power)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
    }
    
    // MARK: - Tab Picker
    
    private var tabPicker: some View {
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { index in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = index
                    }
                } label: {
                    VStack(spacing: 8) {
                        Text(tabs[index])
                            .font(.vyaxisDemiBold(size: 11))
                            .foregroundColor(selectedTab == index ? makeColor : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        
                        Rectangle()
                            .fill(selectedTab == index ? makeColor : Color.clear)
                            .frame(height: 3)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal)
        .background(Color(.secondarySystemBackground))
    }
    
    // MARK: - Tab Content
    
    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case 0: overviewTab
        case 1: powertrainTab
        case 2: capabilitiesTab
        case 3: salesTab
        default: EmptyView()
        }
    }
    
    // MARK: - Overview Tab
    
    private var overviewTab: some View {
        VStack(spacing: 20) {
            // Quick specs grid
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ], spacing: 16) {
                QuickSpecCard(icon: "calendar", title: "Year", value: String(vehicle.year), color: makeColor)
                
                if let bodyStyle = vehicle.bodyStyle {
                    QuickSpecCard(icon: vehicleIcon, title: "Body", value: bodyStyle.capitalized, color: makeColor)
                }
                
                if let drivetrain = vehicle.drivetrain {
                    QuickSpecCard(icon: "gearshape.2", title: "Drivetrain", value: drivetrain, color: makeColor)
                }
                
                if let fuelEconomy = vehicle.formattedFuelEconomy {
                    QuickSpecCard(icon: "fuelpump", title: "Fuel Economy", value: fuelEconomy, color: makeColor)
                }
            }
            .padding(.horizontal)
            
            // Key Features
            if let keyFeatures = vehicle.keyFeatures {
                VStack(alignment: .leading, spacing: 12) {
                    Text("KEY FEATURES")
                        .font(.vyaxisDemiBold(size: 12))
                        .foregroundColor(.secondary)
                    
                    Text(keyFeatures)
                        .font(.body)
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
            }
        }
        .padding(.bottom, 32)
    }
    
    // MARK: - Powertrain Tab
    
    private var powertrainTab: some View {
        VStack(spacing: 20) {
            // Engine info card
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "engine.combustion")
                        .font(.title2)
                        .foregroundColor(makeColor)
                    Text("ENGINE")
                        .font(.vyaxisDemiBold(size: 14))
                        .foregroundColor(.secondary)
                }
                
                if let engineName = vehicle.engineName {
                    Text(engineName)
                        .font(.vyaxisBrand(size: 20))
                }
                
                Divider()
                
                // Power stats
                HStack(spacing: 32) {
                    if let hp = vehicle.horsepower {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(hp)")
                                .font(.vyaxisBrand(size: 32))
                                .foregroundColor(makeColor)
                            Text("Horsepower")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if let torque = vehicle.torque {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(torque)")
                                .font(.vyaxisBrand(size: 32))
                                .foregroundColor(makeColor)
                            Text("lb-ft Torque")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
            .padding(.horizontal)
            
            // Transmission info
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "gearshape.2.fill")
                        .font(.title2)
                        .foregroundColor(makeColor)
                    Text("DRIVETRAIN")
                        .font(.vyaxisDemiBold(size: 14))
                        .foregroundColor(.secondary)
                }
                
                VStack(spacing: 12) {
                    if let transmission = vehicle.transmission {
                        DetailRow(label: "Transmission", value: transmission)
                    }
                    if let drivetrain = vehicle.drivetrain {
                        DetailRow(label: "Drive System", value: drivetrain)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
            .padding(.horizontal)
        }
        .padding(.bottom, 32)
    }
    
    // MARK: - Capabilities Tab
    
    private var capabilitiesTab: some View {
        VStack(spacing: 20) {
            // Towing & Payload
            if vehicle.towingMaxLbs != nil || vehicle.payloadMaxLbs != nil {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "truck.box")
                            .font(.title2)
                            .foregroundColor(makeColor)
                        Text("WORK CAPABILITY")
                            .font(.vyaxisDemiBold(size: 14))
                            .foregroundColor(.secondary)
                    }
                    
                    HStack(spacing: 32) {
                        if let towing = vehicle.towingMaxLbs {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(towing.formatted())")
                                    .font(.vyaxisBrand(size: 28))
                                    .foregroundColor(makeColor)
                                Text("lbs Max Towing")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        if let payload = vehicle.payloadMaxLbs {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(payload.formatted())")
                                    .font(.vyaxisBrand(size: 28))
                                    .foregroundColor(makeColor)
                                Text("lbs Max Payload")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
            }
            
            // Performance & Efficiency
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "gauge.with.needle")
                        .font(.title2)
                        .foregroundColor(makeColor)
                    Text("PERFORMANCE")
                        .font(.vyaxisDemiBold(size: 14))
                        .foregroundColor(.secondary)
                }
                
                VStack(spacing: 12) {
                    if let zeroToSixty = vehicle.zeroToSixtyTime {
                        DetailRow(label: "0-60 mph", value: String(format: "%.1f seconds", zeroToSixty))
                    }
                    if let fuelEconomy = vehicle.formattedFuelEconomy {
                        DetailRow(label: "Fuel Economy", value: fuelEconomy)
                    }
                    if let groundClearance = vehicle.groundClearance {
                        DetailRow(label: "Ground Clearance", value: String(format: "%.1f inches", groundClearance))
                    }
                    if let cargo = vehicle.cargoCubicFeet {
                        DetailRow(label: "Cargo Space", value: String(format: "%.1f cu ft", cargo))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
            .padding(.horizontal)
        }
        .padding(.bottom, 32)
    }
    
    // MARK: - Sales Tab
    
    private var salesTab: some View {
        VStack(spacing: 20) {
            // Sales Tip
            if let salesTip = vehicle.salesTip {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(.yellow)
                        Text("SALES TIP")
                            .font(.vyaxisDemiBold(size: 14))
                            .foregroundColor(.secondary)
                    }
                    
                    Text(salesTip)
                        .font(.body)
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.yellow.opacity(0.15), Color.orange.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(12)
                .padding(.horizontal)
            }
            
            // Competitive Advantage
            if let advantage = vehicle.competitiveAdvantage {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "trophy.fill")
                            .foregroundColor(makeColor)
                        Text("COMPETITIVE ADVANTAGE")
                            .font(.vyaxisDemiBold(size: 14))
                            .foregroundColor(.secondary)
                    }
                    
                    Text(advantage)
                        .font(.body)
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
            }
            
            // Key Features (also shown here for sales context)
            if let keyFeatures = vehicle.keyFeatures {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundColor(makeColor)
                        Text("KEY SELLING POINTS")
                            .font(.vyaxisDemiBold(size: 14))
                            .foregroundColor(.secondary)
                    }
                    
                    Text(keyFeatures)
                        .font(.body)
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
            }
            
            // No sales info fallback
            if vehicle.salesTip == nil && vehicle.competitiveAdvantage == nil && vehicle.keyFeatures == nil {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("No sales notes available for this vehicle.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(32)
            }
        }
        .padding(.bottom, 32)
    }
}

// MARK: - Supporting Views

struct QuickSpecCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(title.uppercased())
                .font(.caption2)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.vyaxisDemiBold(size: 14))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.vyaxisDemiBold(size: 14))
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        VehicleDetailView(vehicle: Vehicle(
            id: "preview",
            year: 2025,
            make: "Ram",
            model: "1500",
            trim: "Laramie",
            bodyStyle: "Truck",
            engineName: "5.7L HEMI V8",
            horsepower: 395,
            torque: 410,
            transmission: "8-Speed Automatic",
            drivetrain: "4WD",
            towingMaxLbs: 12750,
            payloadMaxLbs: 2300,
            fuelEconomyCity: 15,
            fuelEconomyHighway: 22,
            fuelEconomyCombined: 18,
            zeroToSixtyTime: 6.4,
            groundClearance: 9.3,
            cargoCubicFeet: 61.5,
            keyFeatures: "Best-in-class towing, premium leather interior, 12-inch touchscreen",
            salesTip: "Highlight the eTorque mild hybrid system for improved fuel economy",
            competitiveAdvantage: "Smoothest ride in the segment, class-leading interior quality",
            imageUrl: nil,
            msrp: 65990
        ))
    }
}
