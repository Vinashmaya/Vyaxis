//
//  CatalogueViewModel.swift
//  Vyaxis
//
//  ViewModel for Vehicle Catalogue with search and filtering
//

import SwiftUI
import FirebaseFirestore
import Combine

@MainActor
class CatalogueViewModel: ObservableObject {
    @Published var vehicles: [Vehicle] = []
    @Published var filteredVehicles: [Vehicle] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Filters
    @Published var searchText = ""
    @Published var selectedMake: VehicleMake?
    @Published var yearRange: ClosedRange<Int> = 2000...2026
    
    private var listener: ListenerRegistration?
    private let db = Firestore.firestore(database: "bronze-heron")
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupSearchDebounce()
    }
    
    private func setupSearchDebounce() {
        $searchText
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.applyFilters()
            }
            .store(in: &cancellables)
    }
    
    /// Start listening to vehicle catalogue
    func startListening() {
        isLoading = true
        errorMessage = nil
        
        // Query from 'vehicles' collection in bronze-heron database
        listener = db.collection("vehicles")
            .limit(to: 2000)  // Load all vehicles
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = "Failed to load catalogue: \(error.localizedDescription)"
                    print("❌ Catalogue error: \(error)")
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    self.vehicles = []
                    self.applyFilters()
                    return
                }
                
                print("📦 Loaded \(documents.count) vehicle documents")
                
                self.vehicles = documents.compactMap { doc -> Vehicle? in
                    let data = doc.data()
                    
                    // Parse nested objects
                    let identity = data["identity"] as? [String: Any] ?? [:]
                    let capabilities = data["capabilities"] as? [String: Any] ?? [:]
                    let powertrain = data["powertrain"] as? [String: Any] ?? [:]
                    let engine = powertrain["engine"] as? [String: Any] ?? [:]
                    let notes = data["notes"] as? [String: Any] ?? [:]
                    
                    // Debug: Log first vehicle's raw data structure
                    #if DEBUG
                    if self.vehicles.isEmpty {
                        print("🔍 RAW DATA KEYS: \(data.keys.joined(separator: ", "))")
                        print("🔍 IDENTITY: \(identity)")
                        print("🔍 CAPABILITIES: \(capabilities)")
                        print("🔍 POWERTRAIN: \(powertrain)")
                        print("🔍 ENGINE: \(engine)")
                        print("🔍 NOTES: \(notes)")
                    }
                    #endif
                    
                    // Helper function to parse Int from various formats
                    func parseOptionalInt(_ value: Any?) -> Int? {
                        if let intVal = value as? Int { return intVal }
                        if let doubleVal = value as? Double { return Int(doubleVal) }
                        if let stringVal = value as? String, let parsed = Int(stringVal) { return parsed }
                        return nil
                    }
                    
                    // Helper function to parse Double from various formats  
                    func parseOptionalDouble(_ value: Any?) -> Double? {
                        if let doubleVal = value as? Double { return doubleVal }
                        if let intVal = value as? Int { return Double(intVal) }
                        if let stringVal = value as? String, let parsed = Double(stringVal) { return parsed }
                        return nil
                    }
                    
                    // Get year as Int
                    let year = parseOptionalInt(identity["year"]) ?? 0
                    
                    return Vehicle(
                        id: doc.documentID,
                        // Identity
                        year: year,
                        make: identity["make"] as? String ?? "",
                        model: identity["model"] as? String ?? "",
                        trim: identity["trim"] as? String,
                        bodyStyle: identity["body_style"] as? String ?? identity["bodyStyle"] as? String,
                        // Powertrain
                        engineName: engine["name"] as? String,
                        horsepower: parseOptionalInt(engine["horsepower"]),
                        torque: parseOptionalInt(engine["torque"]),
                        transmission: engine["transmission"] as? String,
                        drivetrain: engine["drivetrain"] as? String ?? powertrain["drivetrain"] as? String,
                        // Capabilities
                        towingMaxLbs: parseOptionalInt(capabilities["towing_max_lbs"]),
                        payloadMaxLbs: parseOptionalInt(capabilities["payload_max_lbs"]),
                        fuelEconomyCity: parseOptionalInt(capabilities["fuel_economy_city"]),
                        fuelEconomyHighway: parseOptionalInt(capabilities["fuel_economy_highway"]),
                        fuelEconomyCombined: parseOptionalInt(capabilities["fuel_economy_combined"]),
                        zeroToSixtyTime: parseOptionalDouble(capabilities["0_60_time"]),
                        groundClearance: parseOptionalDouble(capabilities["ground_clearance"]),
                        cargoCubicFeet: parseOptionalDouble(capabilities["cargo_cubic_feet"]),
                        // Notes
                        keyFeatures: notes["key_features"] as? String,
                        salesTip: notes["sales_tip"] as? String,
                        competitiveAdvantage: notes["competitive_advantage"] as? String,
                        // Media
                        imageUrl: data["imageUrl"] as? String ?? data["image_url"] as? String,
                        // Pricing
                        msrp: parseOptionalDouble(capabilities["msrp"]) ?? parseOptionalDouble(data["msrp"])
                    )
                }
                
                print("✅ Parsed \(self.vehicles.count) vehicles")
                self.applyFilters()
            }
    }
    
    /// Stop listening to Firestore updates
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    /// Apply search and filter criteria
    func applyFilters() {
        var result = vehicles
        
        // Filter by make
        if let make = selectedMake {
            result = result.filter { $0.make.lowercased() == make.rawValue.lowercased() }
        }
        
        // Filter by year range
        result = result.filter { yearRange.contains($0.year) }
        
        // Filter by search text
        if !searchText.isEmpty {
            let lowercased = searchText.lowercased()
            result = result.filter { vehicle in
                vehicle.displayName.lowercased().contains(lowercased) ||
                (vehicle.trim?.lowercased().contains(lowercased) ?? false)
            }
        }
        
        filteredVehicles = result
    }
    
    /// Set make filter
    func setMake(_ make: VehicleMake?) {
        selectedMake = make
        applyFilters()
    }
    
    /// Clear all filters
    func clearFilters() {
        selectedMake = nil
        searchText = ""
        yearRange = 2000...2026
        applyFilters()
    }
    
    /// Refresh catalogue
    func refresh() {
        stopListening()
        startListening()
    }
    
    // MARK: - Hierarchical Navigation Helpers
    
    /// Get all unique years sorted descending
    var availableYears: [Int] {
        let years = Set(vehicles.map { $0.year }).filter { $0 > 0 }
        return years.sorted(by: >)
    }
    
    /// Get unique makes for a specific year
    func availableMakes(forYear year: Int) -> [String] {
        let makes = Set(vehicles.filter { $0.year == year }.map { $0.make })
        return makes.sorted()
    }
    
    /// Get unique models for a specific year and make
    func availableModels(forYear year: Int, make: String) -> [String] {
        let models = Set(vehicles.filter { 
            $0.year == year && $0.make.lowercased() == make.lowercased() 
        }.map { $0.model })
        return models.sorted()
    }
    
    /// Get all trims (vehicles) for a specific year, make, and model
    func vehicles(forYear year: Int, make: String, model: String) -> [Vehicle] {
        vehicles.filter {
            $0.year == year &&
            $0.make.lowercased() == make.lowercased() &&
            $0.model.lowercased() == model.lowercased()
        }.sorted { ($0.trim ?? "") < ($1.trim ?? "") }
    }
    
    /// Count vehicles for year
    func vehicleCount(forYear year: Int) -> Int {
        vehicles.filter { $0.year == year }.count
    }
    
    /// Count vehicles for year + make
    func vehicleCount(forYear year: Int, make: String) -> Int {
        vehicles.filter { 
            $0.year == year && $0.make.lowercased() == make.lowercased() 
        }.count
    }
    
    /// Count vehicles for year + make + model
    func vehicleCount(forYear year: Int, make: String, model: String) -> Int {
        vehicles.filter {
            $0.year == year &&
            $0.make.lowercased() == make.lowercased() &&
            $0.model.lowercased() == model.lowercased()
        }.count
    }
}
