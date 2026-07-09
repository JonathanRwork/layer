import SwiftUI
import PhotosUI

struct WardrobeView: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    @State private var selectedCategory: ClothingCategory = .all
    @State private var showingAddClothing = false
    @State private var showingPaywall = false
    @State private var activeLimitError = ""
    @State private var selectedItemID: UUID? = nil
    private let addCardID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
    
    // Filter State
    @State private var searchQuery = ""
    @State private var debouncedSearchQuery = ""
    @State private var searchTask: Task<Void, Never>? = nil
    @FocusState private var isSearchFocused: Bool
    
    // Edit & Delete State
    @State private var editingItem: ClothingItem? = nil
    @State private var itemToDelete: ClothingItem? = nil
    
    var filteredClothingItems: [ClothingItem] {
        let query = debouncedSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return wardrobeViewModel.clothingItems.filter { item in
            // Category filter
            if selectedCategory != .all && item.category != selectedCategory {
                return false
            }
            // Search query text search
            if !query.isEmpty {
                return matchesSearch(item: item, query: query)
            }
            
            return true
        }
    }
    
    private func matchesSearch(item: ClothingItem, query: String) -> Bool {
        let queryLower = query.lowercased()
        
        // Direct matches
        let matchesName = item.name.lowercased().contains(queryLower)
        let matchesColor = item.color?.lowercased().contains(queryLower) ?? false
        let matchesBrand = item.brand?.lowercased().contains(queryLower) ?? false
        let matchesPattern = item.pattern?.lowercased().contains(queryLower) ?? false
        let matchesType = item.type?.lowercased().contains(queryLower) ?? false
        let matchesLength = item.length?.lowercased().contains(queryLower) ?? false
        let matchesTags = item.tags.contains { $0.lowercased().contains(queryLower) }
        
        if matchesName || matchesColor || matchesBrand || matchesPattern || matchesType || matchesLength || matchesTags {
            return true
        }
        
        // Synonym-based matches
        let synonyms: [String: [String]] = [
            "unterhose": ["boxershorts", "slip", "unterwäsche", "panties", "pant", "boxer", "underwear"],
            "unterwäsche": ["boxershorts", "slip", "panties", "pant", "boxer", "socken", "strümpfe", "underwear"],
            "socken": ["strümpfe", "socken", "unterwäsche"],
            "strümpfe": ["socken", "strümpfe"],
            "hemd": ["shirt", "t-shirt", "leinenhemd", "oberteil"],
            "t-shirt": ["shirt", "top", "tshirt", "hemd"],
            "tshirt": ["shirt", "top", "t-shirt", "hemd"],
            "pulli": ["pullover", "strickpulli", "hoodie", "sweater", "wollpullover"],
            "pullover": ["pulli", "strickpulli", "hoodie", "sweater", "wollpullover"],
            "hoodie": ["kapuzenpullover", "pulli", "zip-hoodie"],
            "jacke": ["mantel", "parka", "outerwear", "steppjacke", "daunenjacke", "regenjacke", "windbreaker"],
            "mantel": ["jacke", "parka", "coat"],
            "hose": ["jeans", "chino", "shorts", "pants", "leinenhose", "unterteil"],
            "shorts": ["kurze hose", "boxershorts"],
            "schuhe": ["sneaker", "boots", "stiefel", "laufschuhe", "winterstiefel"],
            "sneaker": ["schuhe", "turnschuhe"],
            "stiefel": ["boots", "schuhe"],
            "mütze": ["beanie", "cap", "kappe", "hut"],
            "brille": ["sonnenbrille", "brille"],
            "schal": ["halstuch", "schal"],
            "gürtel": ["belt", "gürtel"]
        ]
        
        let itemText = "\(item.name) \(item.color ?? "") \(item.brand ?? "") \(item.pattern ?? "") \(item.type ?? "") \(item.tags.joined(separator: " "))".lowercased()
        
        for (key, values) in synonyms {
            if queryLower.contains(key) || key.contains(queryLower) {
                for val in values {
                    if itemText.contains(val) {
                        return true
                    }
                }
            }
        }
        
        return false
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background is handled by ContentView
                
                
                
                VStack(spacing: 0) {
                    // Filters block
                    VStack(spacing: 12) {
                        // Search bar & Add button HStack
                        HStack(spacing: 12) {
                            HStack {
                                SketchedIcon(name: "magnifyingglass", color: .white.opacity(0.6), size: 18)
                                TextField("Suchen...".localized, text: $searchQuery)
                                    .focused($isSearchFocused)
                                    .foregroundColor(.white)
                                    .font(.subheadline)
                                if !searchQuery.isEmpty {
                                    Button {
                                        searchQuery = ""
                                        debouncedSearchQuery = ""
                                        searchTask?.cancel()
                                    } label: {
                                        SketchedIcon(name: "xmark.circle.fill", color: .white.opacity(0.6), size: 16)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                ZStack {
                                    SketchyRectangle(wobble: 1.0, overshoot: 4)
                                        .stroke(Color.white.opacity(0.25), lineWidth: 1.2)
                                }
                            )
                            .premiumFocusGlow(isFocused: isSearchFocused, color: .green)
                            
                            // Add button integrated next to the search bar
                            Button {
                                hapticFeedback(.light)
                                tryAddingClothing()
                            } label: {
                                SketchedIcon(name: "plus", color: .green, size: 20)
                                    .padding(8)
                                    .background(
                                        ZStack {
                                            SketchyCircle(wobble: 1.2, frequency: 3)
                                                .stroke(Color.green.opacity(0.6), lineWidth: 1.2)
                                        }
                                    )
                            }
                            .buttonStyle(.premiumScale)
                        }
                        
                        // Category filters
                        categoryFilterSelector
                    }
                    .padding()
                    .background(
                        ZStack {
                            GeometryReader { geo in
                                Path { path in
                                    path.addPath(sketchyLine(from: CGPoint(x: 0, y: geo.size.height), to: CGPoint(x: geo.size.width, y: geo.size.height), wobble: 1.0))
                                }
                                .stroke(Color.white.opacity(0.22), lineWidth: 1.5)
                            }
                        }
                    )
                    
                    // Main area: Horizontal swipe pages of cards
                    let items = filteredClothingItems
                    if items.isEmpty {
                        Spacer()
                        WardrobeEmptyStateView(
                            searchQuery: $searchQuery,
                            selectedCategory: $selectedCategory,
                            onAddRequested: {
                                hapticFeedback(.medium)
                                tryAddingClothing()
                            },
                            hasItemsAtAll: !wardrobeViewModel.clothingItems.isEmpty
                        )
                        Spacer()
                    } else {
                        GeometryReader { cardGeo in
                            VStack(spacing: 0) {
                                TabView(selection: $selectedItemID) {
                                    ForEach(items) { item in
                                        GeometryReader { proxy in
                                            let minX = proxy.frame(in: .global).minX
                                            let progress = minX / cardGeo.size.width
                                            let scale = 1.0 - min(abs(progress) * 0.1, 0.1)
                                            let rotation = progress * 6
                                            
                                            DetailedClothingCard(
                                                item: item,
                                                editingItem: $editingItem,
                                                itemToDelete: $itemToDelete
                                            )
                                            .padding(.horizontal, 20)
                                            .padding(.vertical, 10)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                            .scaleEffect(scale)
                                            .rotation3DEffect(
                                                .degrees(Double(rotation)),
                                                axis: (x: 0, y: 1, z: 0)
                                            )
                                            .opacity(1.0 - min(abs(progress) * 0.3, 0.3))
                                        }
                                        .frame(width: cardGeo.size.width)
                                        .tag(item.id as UUID?)
                                    }
                                    
                                    GeometryReader { proxy in
                                        let minX = proxy.frame(in: .global).minX
                                        let progress = minX / cardGeo.size.width
                                        let scale = 1.0 - min(abs(progress) * 0.1, 0.1)
                                        let rotation = progress * 6
                                        
                                        AddClothingCard {
                                            hapticFeedback(.medium)
                                            tryAddingClothing()
                                        }
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 10)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .scaleEffect(scale)
                                        .rotation3DEffect(
                                            .degrees(Double(rotation)),
                                            axis: (x: 0, y: 1, z: 0)
                                        )
                                        .opacity(1.0 - min(abs(progress) * 0.3, 0.3))
                                    }
                                    .frame(width: cardGeo.size.width)
                                    .tag(addCardID as UUID?)
                                }
                                .tabViewStyle(.page(indexDisplayMode: .never))
                                .frame(height: max(0, cardGeo.size.height - 50))
                                
                                // Custom Elevated Sketched Page Control Indicator
                                let pageIDs = items.map { $0.id as UUID? } + [addCardID as UUID?]
                                let selectedIndex = pageIDs.firstIndex(of: selectedItemID) ?? 0
                                let dotSpacing: CGFloat = 16
                                let containerWidth: CGFloat = 150
                                
                                HStack(spacing: 10) {
                                    ForEach(0..<pageIDs.count, id: \.self) { index in
                                        let isSelected = selectedIndex == index
                                        ZStack {
                                            if isSelected {
                                                if index < items.count {
                                                    let item = items[index]
                                                    Capsule()
                                                        .fill(item.weatherType.color)
                                                        .frame(width: 14, height: 6)
                                                    SketchyRectangle(wobble: 1.0, overshoot: 2)
                                                        .stroke(item.weatherType.color, lineWidth: 1.0)
                                                        .frame(width: 18, height: 10)
                                                } else {
                                                    SketchedIcon(name: "plus", color: .green, size: 8)
                                                        .frame(width: 14, height: 6)
                                                    SketchyRectangle(wobble: 1.0, overshoot: 2)
                                                        .stroke(Color.green, lineWidth: 1.0)
                                                        .frame(width: 18, height: 10)
                                                }
                                            } else {
                                                if index < items.count {
                                                    Circle()
                                                        .fill(Color.white.opacity(0.25))
                                                        .frame(width: 6, height: 6)
                                                } else {
                                                    SketchedIcon(name: "plus", color: .white.opacity(0.25), size: 6)
                                                        .frame(width: 6, height: 6)
                                                }
                                            }
                                        }
                                        .frame(width: 18, height: 10)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            hapticFeedback(.light)
                                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                                selectedItemID = pageIDs[index]
                                            }
                                        }
                                    }
                                }
                                .frame(width: CGFloat(pageIDs.count) * dotSpacing, alignment: .leading)
                                .offset(x: (containerWidth / 2) - (CGFloat(selectedIndex) * dotSpacing) - (dotSpacing / 2))
                                .frame(width: containerWidth, alignment: .leading)
                                .clipped()
                                .mask(
                                    LinearGradient(
                                        gradient: Gradient(stops: [
                                            .init(color: .clear, location: 0),
                                            .init(color: .black, location: 0.25),
                                            .init(color: .black, location: 0.75),
                                            .init(color: .clear, location: 1)
                                        ]),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .padding(.top, 4)
                                .padding(.bottom, 24) // Elevated padding
                                .frame(height: 40)
                                .animation(.spring(response: 0.35, dampingFraction: 0.82), value: selectedItemID)
                            }
                            .frame(width: cardGeo.size.width)
                        }
                        .onChange(of: filteredClothingItems) { _, newItems in
                            if let first = newItems.first {
                                if selectedItemID == nil || (selectedItemID != addCardID && !newItems.contains(where: { $0.id == selectedItemID })) {
                                    selectedItemID = first.id
                                }
                            } else {
                                selectedItemID = addCardID
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity)
            .clearHostingBackground()
            .navigationTitle("Kleiderschrank".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingAddClothing) {
                AddClothingView(wardrobeViewModel: wardrobeViewModel)
            }
            .sheet(item: $editingItem) { item in
                EditClothingView(wardrobeViewModel: wardrobeViewModel, item: item)
            }
            .alert("Kleidungsstück löschen?".localized, isPresented: Binding(
                get: { itemToDelete != nil },
                set: { if !$0 { itemToDelete = nil } }
            )) {
                Button("Löschen".localized, role: .destructive) {
                    if let item = itemToDelete {
                        withAnimation {
                            wardrobeViewModel.deleteItem(item)
                        }
                    }
                    itemToDelete = nil
                }
                Button("Abbrechen".localized, role: .cancel) {
                    itemToDelete = nil
                }
            } message: {
                if let item = itemToDelete {
                    Text("Möchtest du '".localized + item.name + "' wirklich dauerhaft löschen?".localized)
                }
            }
            .fullScreenCover(isPresented: $showingPaywall) {
                CustomPaywallView()
            }
        }
        .clearHostingBackground()
        .preferredColorScheme(.dark)
        .onAppear {
            if selectedItemID == nil {
                selectedItemID = filteredClothingItems.first?.id ?? addCardID
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ScrollToTop"))) { notification in
            if let tab = notification.object as? Int, tab == 2 {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    selectedCategory = .all
                    searchQuery = ""
                    debouncedSearchQuery = ""
                    searchTask?.cancel()
                    if let first = wardrobeViewModel.clothingItems.first {
                        selectedItemID = first.id
                    }
                }
            }
        }
        .onChange(of: searchQuery) { _, newValue in
            searchTask?.cancel()
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 300_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                    debouncedSearchQuery = newValue
                }
            }
        }
    }
    
    private var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: "111115"),
                Color(hex: "202026"),
                Color(hex: "3A3A45")
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    private var categoryFilterSelector: some View {
        HStack(spacing: 4) {
            ForEach(ClothingCategory.allCases, id: \.self) { category in
                Button {
                    selectedCategory = category
                } label: {
                    Text(category.displayName)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(selectedCategory == category ? .black : .white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            ZStack {
                                if selectedCategory == category {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.white)
                                    SketchyRectangle(wobble: 1.0, overshoot: 2)
                                        .stroke(Color.white, lineWidth: 1.2)
                                } else {
                                    SketchyRectangle(wobble: 0.8, overshoot: 2)
                                        .stroke(Color.white.opacity(0.15), lineWidth: 0.8)
                                }
                            }
                        )
                }
                .buttonStyle(.premiumScale)
            }
        }
        .padding(.vertical, 4)
    }
    
    private func tryAddingClothing() {
        if let limitError = wardrobeViewModel.checkLimitsForAdding() {
            activeLimitError = limitError
            showingPaywall = true
        } else {
            showingAddClothing = true
        }
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}

struct AddClothingCard: View {
    var action: () -> Void
    @State private var isIconPulsing = false
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 24) {
                Spacer()
                
                ZStack {
                    SketchyCircle(wobble: 1.5, frequency: 4)
                        .stroke(Color.green.opacity(0.6), lineWidth: 2.0)
                        .frame(width: 100, height: 100)
                        .scaleEffect(isIconPulsing ? 1.05 : 0.98)
                        .opacity(isIconPulsing ? 0.8 : 1.0)
                    
                    SketchedIcon(name: "plus", color: .green, size: 40)
                        .scaleEffect(isIconPulsing ? 1.0 : 0.92)
                }
                .padding(.bottom, 10)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                        isIconPulsing = true
                    }
                }
                
                VStack(spacing: 8) {
                    Text("Neues Teil hinzufügen".localized)
                        .font(.title3.bold())
                        .foregroundColor(.white)
                    
                    Text("Füge Kleidung per Foto oder manuell hinzu. Die KI analysiert Details für dich.".localized)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .sketchedCard(padding: 20, accentColor: .green, hasBackground: false)
        }
        .buttonStyle(.plain)
    }
}

