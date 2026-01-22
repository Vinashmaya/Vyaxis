//
//  CollectionsSheet.swift
//  Vyaxis
//
//  UI for managing gallery collections
//

import SwiftUI

struct CollectionsSheet: View {
    @ObservedObject var collectionService: CollectionService
    @Binding var selectedCollectionId: String?
    let userId: String
    @Environment(\.dismiss) var dismiss
    
    @State private var showNewCollection = false
    @State private var newCollectionName = ""
    @State private var selectedColor = Collection.defaultColors[0]
    
    var body: some View {
        NavigationStack {
            List {
                // "All" option
                Button(action: {
                    selectedCollectionId = nil
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "tray.full.fill")
                            .foregroundColor(Color(hex: "6366f1"))
                            .frame(width: 32)
                        
                        Text("All Assets")
                            .font(.vyaxisDemiBold(size: 15))
                        
                        Spacer()
                        
                        if selectedCollectionId == nil {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(Color(hex: "6366f1"))
                        }
                    }
                }
                .buttonStyle(.plain)
                
                Section("COLLECTIONS") {
                    if collectionService.collections.isEmpty {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                Image(systemName: "folder.badge.plus")
                                    .font(.title)
                                    .foregroundColor(.secondary)
                                Text("No collections yet")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 20)
                            Spacer()
                        }
                    } else {
                        ForEach(collectionService.collections) { collection in
                            CollectionRow(
                                collection: collection,
                                isSelected: selectedCollectionId == collection.id
                            ) {
                                selectedCollectionId = collection.id
                                dismiss()
                            }
                        }
                        .onDelete { indexSet in
                            deleteCollections(at: indexSet)
                        }
                    }
                }
            }
            .navigationTitle("Collections")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showNewCollection = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showNewCollection) {
                NewCollectionSheet(
                    name: $newCollectionName,
                    selectedColor: $selectedColor,
                    onCreate: createCollection
                )
                .presentationDetents([.height(300)])
            }
            .onAppear {
                if !userId.isEmpty {
                    collectionService.startListening(userId: userId)
                }
            }
        }
    }
    
    private func createCollection() {
        guard !newCollectionName.isEmpty else { return }
        Task {
            try await collectionService.createCollection(
                name: newCollectionName,
                color: selectedColor,
                userId: userId
            )
            newCollectionName = ""
            showNewCollection = false
        }
    }
    
    private func deleteCollections(at indexSet: IndexSet) {
        for index in indexSet {
            let collection = collectionService.collections[index]
            Task {
                try await collectionService.deleteCollection(
                    collectionId: collection.id,
                    userId: userId
                )
            }
        }
    }
}

// MARK: - Collection Row

struct CollectionRow: View {
    let collection: Collection
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Circle()
                    .fill(collection.swiftUIColor)
                    .frame(width: 12, height: 12)
                
                Image(systemName: "folder.fill")
                    .foregroundColor(collection.swiftUIColor)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(collection.name)
                        .font(.vyaxisDemiBold(size: 15))
                    
                    Text("\(collection.assetCount) items")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(collection.swiftUIColor)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - New Collection Sheet

struct NewCollectionSheet: View {
    @Binding var name: String
    @Binding var selectedColor: String
    let onCreate: () -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                TextField("Collection Name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)
                    .submitLabel(.done)
                
                // Color picker
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                    ForEach(Collection.defaultColors, id: \.self) { color in
                        Circle()
                            .fill(Color(hex: color))
                            .frame(width: 40, height: 40)
                            .overlay(
                                Circle()
                                    .stroke(selectedColor == color ? Color.primary : Color.clear, lineWidth: 3)
                                    .padding(2)
                            )
                            .onTapGesture {
                                selectedColor = color
                            }
                    }
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top)
            .navigationTitle("New Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        onCreate()
                    }
                    .disabled(name.isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Collection Chip (for Gallery View)

struct CollectionChip: View {
    let collection: Collection?
    let isActive: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                if let collection = collection {
                    Circle()
                        .fill(collection.swiftUIColor)
                        .frame(width: 8, height: 8)
                    Text(collection.name)
                } else {
                    Image(systemName: "folder")
                    Text("All")
                }
            }
            .font(.vyaxisDemiBold(size: 12))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isActive ? Color(hex: "6366f1").opacity(0.2) : Color(.systemGray6))
            .foregroundColor(isActive ? Color(hex: "6366f1") : .primary)
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}
