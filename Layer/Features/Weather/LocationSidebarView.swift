import SwiftUI

struct LocationSidebarView: View {
    @Binding var isPresented: Bool
    @ObservedObject var viewModel: WeatherViewModel
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool
    
    var body: some View {
        ZStack {
            // Glassmorphic background
            ZStack {
                Color(hex: "0A0E17").opacity(0.85)
                Rectangle()
                    .fill(.ultraThinMaterial)
            }
            .ignoresSafeArea()
            
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 15) {
                    HStack {
                        Text("Meine Orte".localized)
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            isPresented = false
                        } label: {
                            SketchedIcon(name: "xmark.circle.fill", color: .white.opacity(0.5), size: 22)
                        }
                    }
                    
                    HStack {
                        SketchedIcon(name: "magnifyingglass", color: .white.opacity(0.6), size: 18)
                        TextField("Ort suchen...".localized, text: $searchText)
                            .focused($isSearchFocused)
                            .submitLabel(.search)
                            .foregroundColor(.white)
                            .onSubmit {
                                if !searchText.isEmpty {
                                    viewModel.addCity(name: searchText)
                                    searchText = ""
                                }
                            }
                    }
                    .padding(12)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(15)
                    .premiumFocusGlow(isFocused: isSearchFocused, color: .cyan)
                }
                .padding(.horizontal)
                .padding(.top, 20)
                
                ScrollView {
                    VStack(spacing: 12) {
                        LocationTile(
                            name: "Aktueller Standort".localized,
                            icon: "location.fill",
                            isSelected: viewModel.selectedLocation.isCurrentLocation,
                            temp: viewModel.selectedLocation.isCurrentLocation ? "\(Int(viewModel.averageTemperature ?? 0))°" : ""
                        ) {
                            viewModel.selectLocation(.currentLocation())
                            isPresented = false
                        }
                        
                        ForEach(viewModel.savedLocations) { loc in
                            LocationTile(
                                name: loc.name,
                                icon: "building.2.fill",
                                x_dummy: 0, // dummy to ensure unique chunk matching if needed, but not needed
                                isSelected: viewModel.selectedLocation == loc,
                                temp: "",
                                isDeleteable: true,
                                onDelete: {
                                    if let index = viewModel.savedLocations.firstIndex(where: { $0.id == loc.id }) {
                                        viewModel.deleteLocation(at: IndexSet(integer: index))
                                    }
                                }
                            ) {
                                viewModel.selectLocation(loc)
                                isPresented = false
                            }
                        }
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct LocationTile: View {
    let name: String
    let icon: String
    var x_dummy: Int = 0 // Dummy parameter to matches with foreach
    let isSelected: Bool
    let temp: String
    var isDeleteable: Bool = false
    var onDelete: () -> Void = {}
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 15) {
                SketchedIcon(name: icon, color: isSelected ? .blue : .white.opacity(0.6), size: 22)
                    .frame(width: 30)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.headline)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                    if isSelected {
                        Text("Ausgewählt".localized)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.blue)
                    }
                }
                
                Spacer()
                
                Text(temp)
                    .font(.title3.monospacedDigit())
                    .foregroundColor(.white.opacity(0.8))
                
                if isDeleteable {
                    Button(action: onDelete) {
                        SketchedIcon(name: "trash.fill", color: .red.opacity(0.7), size: 16)
                            .padding(8)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 5)
                }
            }
            .padding()
            .background(
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.blue.opacity(0.5), lineWidth: 1)
                    }
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(isSelected ? 0.15 : 0.05))
                }
            )
        }
        .buttonStyle(.premiumScale)
    }
}
