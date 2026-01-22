//
//  CatalogueView.swift
//  Vyaxis
//
//  Hierarchical vehicle catalogue: Year → Make → Model → Trim → Detail
//

import SwiftUI

struct CatalogueView: View {
    @StateObject private var viewModel = CatalogueViewModel()
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if viewModel.isLoading {
                    loadingView
                } else if let error = viewModel.errorMessage {
                    errorView(error)
                } else {
                    yearSelectionGrid
                }
            }
            .navigationTitle("Catalogue")
            .onAppear {
                viewModel.startListening()
            }
            .onDisappear {
                viewModel.stopListening()
            }
        }
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading Inventory...")
                .font(.vyaxisMedium(size: 16))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Error View
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            Text("Unable to Load")
                .font(.vyaxisBrand(size: 20))
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                viewModel.refresh()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Year Selection Grid
    private var yearSelectionGrid: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select Year")
                        .font(.vyaxisBrand(size: 24))
                    Text("\(viewModel.vehicles.count) vehicles in inventory")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Year cards grid
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16)
                ], spacing: 16) {
                    ForEach(viewModel.availableYears, id: \.self) { year in
                        NavigationLink(destination: MakeSelectionView(
                            viewModel: viewModel,
                            selectedYear: year
                        )) {
                            YearCard(
                                year: year,
                                count: viewModel.vehicleCount(forYear: year)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
    }
}

// MARK: - Year Card
struct YearCard: View {
    let year: Int
    let count: Int
    
    var body: some View {
        VStack(spacing: 12) {
            Text(String(year))
                .font(.vyaxisBrand(size: 32))
                .foregroundColor(.primary)
            
            Text("\(count) vehicles")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator), lineWidth: 1)
        )
    }
}

// MARK: - Make Selection View
struct MakeSelectionView: View {
    @ObservedObject var viewModel: CatalogueViewModel
    let selectedYear: Int
    
    private let makeColors: [String: Color] = [
        "chrysler": .blue,
        "dodge": .red,
        "jeep": .green,
        "ram": .orange
    ]
    
    private let makeIcons: [String: String] = [
        "chrysler": "c.circle.fill",
        "dodge": "d.circle.fill",
        "jeep": "j.circle.fill",
        "ram": "r.circle.fill"
    ]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select Make")
                        .font(.vyaxisBrand(size: 24))
                    Text("\(selectedYear) Model Year")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Make cards
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16)
                ], spacing: 16) {
                    ForEach(viewModel.availableMakes(forYear: selectedYear), id: \.self) { make in
                        NavigationLink(destination: ModelSelectionView(
                            viewModel: viewModel,
                            selectedYear: selectedYear,
                            selectedMake: make
                        )) {
                            MakeCard(
                                make: make,
                                count: viewModel.vehicleCount(forYear: selectedYear, make: make),
                                color: makeColors[make.lowercased()] ?? .gray,
                                icon: makeIcons[make.lowercased()] ?? "car.fill"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .navigationTitle(String(selectedYear))
    }
}

// MARK: - Make Card
struct MakeCard: View {
    let make: String
    let count: Int
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 36))
                .foregroundColor(color)
            
            Text(make.capitalized)
                .font(.vyaxisBrand(size: 18))
                .foregroundColor(.primary)
            
            Text("\(count) models")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(color.opacity(0.5), lineWidth: 2)
        )
    }
}

// MARK: - Model Selection View
struct ModelSelectionView: View {
    @ObservedObject var viewModel: CatalogueViewModel
    let selectedYear: Int
    let selectedMake: String
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select Model")
                        .font(.vyaxisBrand(size: 24))
                    Text("\(selectedYear) \(selectedMake.capitalized)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Model list
                VStack(spacing: 12) {
                    ForEach(viewModel.availableModels(forYear: selectedYear, make: selectedMake), id: \.self) { model in
                        NavigationLink(destination: TrimSelectionView(
                            viewModel: viewModel,
                            selectedYear: selectedYear,
                            selectedMake: selectedMake,
                            selectedModel: model
                        )) {
                            CatalogueModelRow(
                                model: model,
                                count: viewModel.vehicleCount(forYear: selectedYear, make: selectedMake, model: model)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .navigationTitle(selectedMake.capitalized)
    }
}

// MARK: - Catalogue Model Row
struct CatalogueModelRow: View {
    let model: String
    let count: Int
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(model)
                    .font(.vyaxisMedium(size: 18))
                    .foregroundColor(.primary)
                Text("\(count) trim\(count == 1 ? "" : "s") available")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

// MARK: - Trim Selection View
struct TrimSelectionView: View {
    @ObservedObject var viewModel: CatalogueViewModel
    let selectedYear: Int
    let selectedMake: String
    let selectedModel: String
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select Trim")
                        .font(.vyaxisBrand(size: 24))
                    Text("\(selectedYear) \(selectedMake.capitalized) \(selectedModel)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Trim list with details
                VStack(spacing: 16) {
                    ForEach(viewModel.vehicles(forYear: selectedYear, make: selectedMake, model: selectedModel)) { vehicle in
                        NavigationLink(destination: VehicleDetailView(vehicle: vehicle)) {
                            TrimCard(vehicle: vehicle)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .navigationTitle(selectedModel)
    }
}

// MARK: - Trim Card
struct TrimCard: View {
    let vehicle: Vehicle
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(vehicle.trim ?? "Base")
                        .font(.vyaxisMedium(size: 18))
                        .foregroundColor(.primary)
                    
                    if let msrp = vehicle.msrp {
                        Text("Starting at $\(Int(msrp).formatted())")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            
            // Quick specs
            if let engine = vehicle.engineName {
                HStack(spacing: 16) {
                    Label(engine, systemImage: "engine.combustion")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

#Preview {
    CatalogueView()
}
