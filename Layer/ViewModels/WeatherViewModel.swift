import Foundation
import Combine
import CoreLocation
import MapKit
import SwiftUI
import FirebaseFirestore
import FirebaseAuth

@MainActor
class TimeTravelStore: ObservableObject {
    @Published var offset: Double? = nil
    @Published var isDragging: Bool = false
}

@MainActor
class WeatherViewModel: ObservableObject {
    private let geminiService: GeminiServiceProtocol
    @Published var weatherResults: [WeatherData] = []
    @Published var hourlyForecast: [HourlyForecast] = []
    @Published var dailyForecast: [DailyForecast] = []
    @Published var pollenResults: [PollenData] = []
    @Published var clothingAdvice: ClothingAdvice = ClothingAdvice.empty()
    @Published var aiClothingAdvice: GeminiService.AIOutfitResponse? = nil
    @Published var isAIClothingLoading: Bool = false
    @Published var aiClothingError: String? = nil
    @Published var showPaywall = false
    @Published var fashionTrends: FashionTrendSummary = .empty()
    @Published var isTrendsLoading: Bool = false
    
    @Published var averageTemperature: Double?
    @Published var averageApparentTemperature: Double?
    @Published var averageHumidity: Int?
    @Published var averageWindSpeed: Double?
    @Published var averageUVIndex: Double?
    @Published var averageVisibility: Double?
    @Published var averagePressure: Double?
    
    @Published var mainIcon: String = "cloud.sun.fill"
    @Published var conclusion: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isGameActive: Bool = false
    
    @Published var savedLocations: [WeatherLocation] = []
    @Published var selectedLocation: WeatherLocation = WeatherLocation.currentLocation()
    @Published var locationAuthStatus: CLAuthorizationStatus = .notDetermined
    
    let timeTravelStore = TimeTravelStore()
    
    var timeTravelOffset: Double? {
        get { timeTravelStore.offset }
        set {
            objectWillChange.send()
            timeTravelStore.offset = newValue
        }
    }
    
    private func interpolatedValue(offset: Double, getValue: (HourlyForecast) -> Double) -> Double {
        let floorOffset = floor(offset)
        let fraction = offset - floorOffset
        
        guard let f1 = forecastFor(offset: floorOffset) else { return 0.0 }
        
        if fraction == 0.0 {
            return getValue(f1)
        }
        
        guard let f2 = forecastFor(offset: floorOffset + 1.0) else {
            return getValue(f1)
        }
        
        let v1 = getValue(f1)
        let v2 = getValue(f2)
        return v1 + (v2 - v1) * fraction
    }

    func activeTemperature(offset: Double?) -> Double {
        guard let o = offset else { return averageTemperature ?? 15.0 }
        return interpolatedValue(offset: o, getValue: { $0.temperature })
    }
    
    func activeTemperature() -> Double {
        activeTemperature(offset: timeTravelStore.offset)
    }
    
    func activeApparentTemperature(offset: Double?) -> Double? {
        guard let o = offset else { return averageApparentTemperature }
        return interpolatedValue(offset: o, getValue: { $0.apparentTemperature })
    }
    
    func activeApparentTemperature() -> Double? {
        activeApparentTemperature(offset: timeTravelStore.offset)
    }
    
    func activeIcon(offset: Double?) -> String {
        if let o = offset, let forecast = forecastFor(offset: o) {
            return forecast.icon
        }
        return mainIcon
    }
    
    func activeIcon() -> String {
        activeIcon(offset: timeTravelStore.offset)
    }
    
    func targetDate(offset: Double?) -> Date {
        let currentDate = Date()
        guard let o = offset else { return currentDate }
        
        let calendar = Calendar.current
        let minutes = calendar.component(.minute, from: currentDate)
        let seconds = calendar.component(.second, from: currentDate)
        let remainder = minutes % 15
        let adjustment: TimeInterval
        if remainder < 8 {
            adjustment = -Double(remainder) * 60.0
        } else {
            adjustment = Double(15 - remainder) * 60.0
        }
        let snappedCurrentDate = currentDate.addingTimeInterval(adjustment - Double(seconds))
        return snappedCurrentDate.addingTimeInterval(o * 3600.0)
    }
    
    func activeHour(offset: Double?) -> Int {
        let date = targetDate(offset: offset)
        return Calendar.current.component(.hour, from: date)
    }
    
    func activeHour() -> Int {
        activeHour(offset: timeTravelStore.offset)
    }
    
    func activeHourDouble(offset: Double?) -> Double {
        let date = targetDate(offset: offset)
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let second = calendar.component(.second, from: date)
        return Double(hour) + Double(minute) / 60.0 + Double(second) / 3600.0
    }
    
    func activeHourDouble() -> Double {
        activeHourDouble(offset: timeTravelStore.offset)
    }
    
    func activeHourAndMinute(offset: Double?) -> (hour: Int, minute: Int) {
        let date = targetDate(offset: offset)
        let calendar = Calendar.current
        return (calendar.component(.hour, from: date), calendar.component(.minute, from: date))
    }
    
    func forecastFor(offset: Double) -> HourlyForecast? {
        let date = targetDate(offset: offset)
        return hourlyForecast.min(by: {
            abs($0.time.timeIntervalSince(date)) < abs($1.time.timeIntervalSince(date))
        })
    }
    
    private let weatherService = WeatherService()
    private let locationManager = LocationManager()
    private let locationsKey = "SavedWeatherLocations"
    private var refreshTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()
    private var dbListener: ListenerRegistration?
    
    init(geminiService: GeminiServiceProtocol = GeminiService()) {
        self.geminiService = geminiService
        loadSavedLocations()
        setupLocationTracking()
        
        // Listen to Auth state changes and setup cloud syncing for locations
        AuthService.shared.$currentUser
            .receive(on: RunLoop.main)
            .sink { [weak self] user in
                guard let self = self else { return }
                if let user = user {
                    self.setupCloudLocationsSync(for: user.uid)
                } else {
                    self.clearCloudLocationsSync()
                }
            }
            .store(in: &cancellables)
        
        fetchTrends(force: false)
        
        // Prevents abrupt prompt on launch: only request location if already authorized/determined.
        if selectedLocation.isCurrentLocation && locationManager.authorizationStatus != .notDetermined {
            locationManager.requestLocation()
        }
        
        // Forward TimeTravelStore publications to update parent views (e.g. global background in ContentView)
        timeTravelStore.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    private func setupLocationTracking() {
        locationManager.$location
            .compactMap { $0 }
            .sink { [weak self] loc in
                guard let self = self else { return }
                if self.selectedLocation.isCurrentLocation {
                    self.refreshWeather(lat: loc.latitude, lon: loc.longitude)
                }
            }
            .store(in: &cancellables)
            
        locationManager.$authorizationStatus
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.locationAuthStatus = status
            }
            .store(in: &cancellables)
    }
    
    func requestLocationPermission() {
        locationManager.requestLocation()
    }
    
    func refreshWeather(lat: Double, lon: Double) {
        refreshTask?.cancel()
        isLoading = true
        errorMessage = nil
        
        refreshTask = Task {
            do {
                let (current, hourly, daily, pollen) = try await weatherService.fetchAllWeather(lat: lat, lon: lon)
                if Task.isCancelled { return }
                
                self.weatherResults = current
                self.hourlyForecast = hourly
                self.dailyForecast = daily
                self.pollenResults = pollen
                self.calculateAggregates()
                self.isLoading = false
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = "Fehler beim Laden."
                    self.isLoading = false
                }
            }
        }
    }
    
    func selectLocation(_ location: WeatherLocation) {
        self.selectedLocation = location
        if !location.isCurrentLocation {
            refreshWeather(lat: location.latitude, lon: location.longitude)
        } else if let loc = locationManager.location {
            refreshWeather(lat: loc.latitude, lon: loc.longitude)
        } else {
            locationManager.requestLocation()
        }
    }
    
    func refreshSelectedLocation() {
        fetchTrends(force: true)
        if selectedLocation.isCurrentLocation {
            if let loc = locationManager.location {
                refreshWeather(lat: loc.latitude, lon: loc.longitude)
            } else {
                locationManager.requestLocation()
            }
        } else {
            refreshWeather(lat: selectedLocation.latitude, lon: selectedLocation.longitude)
        }
    }
    
    func fetchTrends(force: Bool = false) {
        Task {
            if force || self.fashionTrends.isStale {
                self.isTrendsLoading = true
                var summary = await TrendService.fetchFashionTrends()
                
                // Fallback-Werte falls API-Aufruf fehlschlägt oder Key fehlt
                summary.trendColor = "Cobaltblau"
                summary.trendColorHex = "#0047AB"
                summary.trendColorSourceUrl = "https://www.whowhatwear.com"
                summary.extractedKeyItems = [
                    ExtractedKeyItem(name: "Leinenkleider", sourceUrl: "https://www.oui.com"),
                    ExtractedKeyItem(name: "Spitzen-Röcke", sourceUrl: "https://www.heuritech.com"),
                    ExtractedKeyItem(name: "Weite Leinenhosen", sourceUrl: "https://www.oui.com")
                ]
                
                if !summary.trends.isEmpty {
                    do {
                        let activeModel = AIModelConfig.Gemini.outfitModel
                        
                        if let extracted = try await geminiService.extractStructuredTrends(
                            from: summary.promptDescription,
                            model: activeModel
                        ) {
                            summary.trendColor = extracted.trendColor
                            summary.trendColorHex = extracted.trendColorHex
                            summary.trendColorSourceUrl = extracted.trendColorSourceUrl
                            summary.extractedKeyItems = extracted.keyItems.map {
                                ExtractedKeyItem(name: $0.name, sourceUrl: $0.sourceUrl)
                            }
                        }
                    } catch {
                        #if DEBUG
                        print("Failed to extract structured trends from AI: \(error.localizedDescription)")
                        #endif
                    }
                }
                
                if !Task.isCancelled {
                    self.fashionTrends = summary
                }
                self.isTrendsLoading = false
            }
        }
    }
    
    func addCity(name: String) {
        guard RateLimiter.shared.isAllowed(action: "add_location", maxRequests: 5, perSeconds: 15) else {
            return
        }
        
        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = name
        searchRequest.resultTypes = .address
        
        let search = MKLocalSearch(request: searchRequest)
        search.start { [weak self] response, error in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if let mapItem = response?.mapItems.first {
                    let newLoc = WeatherLocation(
                        id: UUID(),
                        name: mapItem.name ?? name,
                        latitude: mapItem.location.coordinate.latitude,
                        longitude: mapItem.location.coordinate.longitude,
                        isCurrentLocation: false
                    )
                    
                    // Optimistic local update
                    self.savedLocations.append(newLoc)
                    self.saveLocations()
                    self.selectLocation(newLoc)
                    
                    if let user = AuthService.shared.currentUser {
                        // Sync to Firestore
                        let docRef = Firestore.firestore().collection("users").document(user.uid).collection("locations").document(newLoc.id.uuidString)
                        if let dict = self.locationToDictionary(newLoc) {
                            docRef.setData(dict, merge: true) { error in
                                if let error = error {
                                    #if DEBUG
                                    print("Failed to save location to cloud: \(error.localizedDescription)")
                                    #endif
                                }
                            }
                        }
                    }
                } else {
                    self.errorMessage = "Ort '\(name)' konnte nicht gefunden werden."
                }
            }
        }
    }
    
    func deleteLocation(at offsets: IndexSet) {
        guard RateLimiter.shared.isAllowed(action: "delete_location", maxRequests: 10, perSeconds: 10) else {
            return
        }
        
        // Collect items to delete before removing from array
        let itemsToDelete = offsets.map { savedLocations[$0] }
        
        // Optimistic local delete
        savedLocations.remove(atOffsets: offsets)
        saveLocations()
        
        if let user = AuthService.shared.currentUser {
            // Sync deletion to Firestore
            for loc in itemsToDelete {
                let docRef = Firestore.firestore().collection("users").document(user.uid).collection("locations").document(loc.id.uuidString)
                docRef.delete { error in
                    if let error = error {
                        #if DEBUG
                        print("Failed to delete location from cloud: \(error.localizedDescription)")
                        #endif
                    }
                }
            }
        }
    }
    
    // MARK: - Cloud Synchronization for Locations
    
    private var hasCompletedLocationSync = false
    
    private func setupCloudLocationsSync(for userId: String) {
        hasCompletedLocationSync = false
        dbListener?.remove()
        
        let locationsRef = Firestore.firestore().collection("users").document(userId).collection("locations")
        dbListener = locationsRef.addSnapshotListener { [weak self] querySnapshot, error in
            guard let self = self else { return }
            if let error = error {
                #if DEBUG
                print("Error listening for location updates: \(error.localizedDescription)")
                #endif
                return
            }
            
            guard let documents = querySnapshot?.documents else { return }
            
            var cloudLocations: [WeatherLocation] = []
            for document in documents {
                let data = document.data()
                if let loc = self.dictionaryToLocation(data) {
                    cloudLocations.append(loc)
                }
            }
            
            if !self.hasCompletedLocationSync {
                // Initial sync: merge local-only locations into the cloud
                self.hasCompletedLocationSync = true
                self.mergeLocalLocationsToCloud(localLocations: self.savedLocations, cloudLocations: cloudLocations, userId: userId)
            }
            
            // Cloud is the source of truth
            self.savedLocations = cloudLocations
            self.saveLocations()
        }
    }
    
    private func clearCloudLocationsSync() {
        dbListener?.remove()
        dbListener = nil
        hasCompletedLocationSync = false
        loadSavedLocations()
    }
    
    /// Merges local-only locations into the cloud
    private func mergeLocalLocationsToCloud(localLocations: [WeatherLocation], cloudLocations: [WeatherLocation], userId: String) {
        let cloudIds = Set(cloudLocations.map { $0.id })
        let localOnlyLocations = localLocations.filter { !cloudIds.contains($0.id) }
        
        guard !localOnlyLocations.isEmpty else { return }
        
        let locationsRef = Firestore.firestore().collection("users").document(userId).collection("locations")
        
        for loc in localOnlyLocations {
            let docRef = locationsRef.document(loc.id.uuidString)
            Task {
                do {
                    if let dict = self.locationToDictionary(loc) {
                        try await docRef.setData(dict)
                    }
                } catch {
                    #if DEBUG
                    print("Error merging local location to cloud: \(error.localizedDescription)")
                    #endif
                }
            }
        }
    }
    
    private func locationToDictionary(_ loc: WeatherLocation) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(loc) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data, options: .allowFragments)) as? [String: Any]
    }
    
    private func dictionaryToLocation(_ dict: [String: Any]) -> WeatherLocation? {
        guard let data = try? JSONSerialization.data(withJSONObject: dict, options: []) else { return nil }
        return try? JSONDecoder().decode(WeatherLocation.self, from: data)
    }
    
    private func loadSavedLocations() {
        if let data = UserDefaults.standard.data(forKey: locationsKey),
           let decoded = try? JSONDecoder().decode([WeatherLocation].self, from: data) {
            savedLocations = decoded
        }
    }
    
    private func saveLocations() {
        if let encoded = try? JSONEncoder().encode(savedLocations) {
            UserDefaults.standard.set(encoded, forKey: locationsKey)
        }
    }
    
    private func calculateAggregates() {
        guard !weatherResults.isEmpty else { return }
        
        let temps = weatherResults.map { $0.temperature }
        self.averageTemperature = temps.reduce(0, +) / Double(temps.count)
        
        let apparentTemps = weatherResults.map { $0.apparentTemperature }
        self.averageApparentTemperature = apparentTemps.reduce(0, +) / Double(apparentTemps.count)
        
        let humidities = weatherResults.map { $0.humidity }.filter { $0 > 0 }
        if !humidities.isEmpty { self.averageHumidity = humidities.reduce(0, +) / humidities.count }
        
        let winds = weatherResults.map { $0.windSpeed }
        self.averageWindSpeed = winds.reduce(0, +) / Double(winds.count)
        
        let uvs = weatherResults.compactMap { $0.uvIndex }
        if !uvs.isEmpty { self.averageUVIndex = uvs.reduce(0, +) / Double(uvs.count) }
        
        let visibilities = weatherResults.compactMap { $0.visibility }
        if !visibilities.isEmpty { self.averageVisibility = visibilities.reduce(0, +) / Double(visibilities.count) }
        
        let pressures = weatherResults.compactMap { $0.pressure }
        if !pressures.isEmpty { self.averagePressure = pressures.reduce(0, +) / Double(pressures.count) }
        
        self.mainIcon = weatherResults.first?.icon ?? "cloud.sun.fill"
        SketchStyleManager.shared.updateWeather(iconName: self.mainIcon, temperature: self.averageTemperature ?? 20.0)
        
        // Load wardrobe items for custom suggestions
        let wardrobeItems = loadWardrobeItems()
        
        // Calculate Clothing Advice
        if let currentData = weatherResults.first {
            self.clothingAdvice = ClothingAdvisor.getAdvice(data: currentData, hourly: self.hourlyForecast, wardrobeItems: wardrobeItems)
            self.generateAIClothingAdvice(wardrobeItems: wardrobeItems, force: false)
        }
        
        // Calculate advice for future days
        for i in 0..<self.dailyForecast.count {
            let day = self.dailyForecast[i]
            let dayHourly = self.hourlyForecast.filter { Calendar.current.isDate($0.time, inSameDayAs: day.date) }
            self.dailyForecast[i].clothingAdvice = ClothingAdvisor.getDailyAdvice(day: day, hourly: dayHourly, wardrobeItems: wardrobeItems)
        }
        
        let minTemp = temps.min() ?? 0
        let maxTemp = temps.max() ?? 0
        let diff = maxTemp - minTemp
        
        if diff < 1.5 {
            conclusion = "Sehr hohe Einigkeit unter den Anbietern."
        } else {
            conclusion = "Unterschiedliche Vorhersagen (\(String(format: "%.1f", diff))°C Abweichung)."
        }
    }
    
    private func loadWardrobeItems() -> [ClothingItem] {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let fileURL = paths[0].appendingPathComponent("wardrobe_items.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            return try decoder.decode([ClothingItem].self, from: data)
        } catch {
            return []
        }
    }
    
    private var lastAIRequestTime: Date? = nil

    func generateAIClothingAdvice(wardrobeItems: [ClothingItem], force: Bool = false) {
        guard let currentData = weatherResults.first else { return }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayString = formatter.string(from: Date())
        
        // 1. Caching Check: If not forced, load cached advice from today
        if !force {
            let cachedDate = UserDefaults.standard.string(forKey: "cachedAIClothingAdviceDate") ?? ""
            if cachedDate == todayString,
               let cachedData = UserDefaults.standard.data(forKey: "cachedAIClothingAdvice"),
               let decoded = try? JSONDecoder().decode(GeminiService.AIOutfitResponse.self, from: cachedData) {
                self.aiClothingAdvice = decoded
                self.isAIClothingLoading = false
                return
            }
        }
        
        // 2. Free Tier / Plus Tier Limit Check: Max 1 outfit for Free, 10 for Plus, Pro is unlimited
        if force && !SubscriptionManager.shared.isPro {
            let lastDateString = UserDefaults.standard.string(forKey: "outfitCreationsLastDate") ?? ""
            let count = UserDefaults.standard.integer(forKey: "outfitCreationsCount_today")
            let limit = SubscriptionManager.shared.isPlus ? 10 : 1
            
            if lastDateString == todayString && count >= limit {
                let errorMsg = LanguageManager.shared.selectedLanguage == .english
                    ? "You have reached your daily limit of \(limit) KI-Outfits. Upgrade for more."
                    : "Du hast dein tägliches Limit von \(limit) KI-Outfits erreicht. Upgrade für unbegrenzte Outfits."
                self.aiClothingError = errorMsg
                self.isAIClothingLoading = false
                
                // Set flag to trigger paywall
                self.showPaywall = true
                return
            }
        }
        
        // Rate limiting: 15s for manual refresh, 300s (5 mins) for automatic updates
        let now = Date()
        if let lastRequest = lastAIRequestTime {
            let timeSinceLast = now.timeIntervalSince(lastRequest)
            let limit: TimeInterval = force ? 15.0 : 300.0
            if timeSinceLast < limit {
                #if DEBUG
                print("Gemini AI Request throttled: \(timeSinceLast)s elapsed (limit: \(limit)s)")
                #endif
                return
            }
        }
        
        lastAIRequestTime = now
        
        isAIClothingLoading = true
        aiClothingError = nil
        
        let headSens = UserDefaults.standard.string(forKey: "bodyTemp_headNeckShoulders") ?? "neutral"
        let armsSens = UserDefaults.standard.string(forKey: "bodyTemp_armsUnderarms") ?? "neutral"
        let torsoSens = UserDefaults.standard.string(forKey: "bodyTemp_chestBackBelly") ?? "neutral"
        let pelvisSens = UserDefaults.standard.string(forKey: "bodyTemp_buttIntimate") ?? "neutral"
        let legsSens = UserDefaults.standard.string(forKey: "bodyTemp_thighCalf") ?? "neutral"
        let feetSens = UserDefaults.standard.string(forKey: "bodyTemp_footSoleHeel") ?? "neutral"
        
        let stylePref = UserDefaults.standard.string(forKey: "outfitStylePreference") ?? "Regular"
        
        let pollenList = pollenResults.map { "\($0.name) (\($0.levelDescription))" }
        let next4Hours = Array(hourlyForecast.prefix(4))
        let weatherDevelopment: String
        if next4Hours.isEmpty {
            weatherDevelopment = "Keine Vorhersage für die nächsten Stunden verfügbar."
        } else {
            weatherDevelopment = next4Hours.map { hour in
                let hourStr = DateFormatter.localizedString(from: hour.time, dateStyle: .none, timeStyle: .short)
                return "\(hourStr): \(Int(hour.temperature))°C (gefühlt \(Int(hour.apparentTemperature))°C), Regenrisiko: \(hour.precipitationProbability)%, Wind: \(Int(hour.windSpeed ?? 0)) km/h, UV: \(Int(hour.uvIndex ?? 0))"
            }.joined(separator: "; ")
        }
        
        Task {
            do {
                // Trend-Daten laden (mit Cache)
                if self.fashionTrends.isStale {
                    self.isTrendsLoading = true
                    self.fashionTrends = await TrendService.fetchFashionTrends()
                    self.isTrendsLoading = false
                }
                
                let trendContext = self.fashionTrends.promptDescription
                
                // Vorfilterung: Nur wetterpassende Kleidungsstücke an die KI senden
                let currentTemp = currentData.apparentTemperature // Gefühlte Temperatur als Basis
                let isRainy = currentData.condition.lowercased().contains("rain")
                    || currentData.condition.lowercased().contains("regen")
                    || currentData.condition.lowercased().contains("drizzle")
                    || currentData.condition.lowercased().contains("shower")
                
                var suitableWeatherTypes: Set<WeatherSuitability> = []
                if isRainy { suitableWeatherTypes.insert(.rainy) }
                if currentTemp < 5 { suitableWeatherTypes.insert(.freezing) }
                if currentTemp >= 5 && currentTemp < 15 { suitableWeatherTypes.insert(.cold) }
                // Freezing-Items passen auch bei Cold
                if currentTemp < 15 { suitableWeatherTypes.insert(.freezing) }
                if currentTemp >= 5 && currentTemp <= 22 { suitableWeatherTypes.insert(.cold) }
                if currentTemp >= 12 && currentTemp <= 25 { suitableWeatherTypes.insert(.mild) }
                if currentTemp > 22 { suitableWeatherTypes.insert(.hot) }
                
                let filteredItems = wardrobeItems.filter { suitableWeatherTypes.contains($0.weatherType) }
                // Fallback: Wenn zu wenig Items übrig, alle senden (KI filtert dann)
                let itemsForAI = filteredItems.count >= 3 ? filteredItems : wardrobeItems
                
                let activeModel = AIModelConfig.Gemini.outfitModel
                
                if let response = try await geminiService.generateOutfit(
                    weatherTemp: currentData.temperature,
                    apparentTemp: currentData.apparentTemperature,
                    humidity: Double(currentData.humidity),
                    windSpeed: currentData.windSpeed,
                    uvIndex: currentData.uvIndex ?? 0,
                    weatherCondition: currentData.condition,
                    weatherDevelopment: weatherDevelopment,
                    pollenList: pollenList,
                    headSens: headSens,
                    armsSens: armsSens,
                    torsoSens: torsoSens,
                    pelvisSens: pelvisSens,
                    legsSens: legsSens,
                    feetSens: feetSens,
                    stylePreference: stylePref,
                    wardrobeItems: itemsForAI,
                    trendContext: trendContext,
                    model: activeModel
                ) {
                    self.aiClothingAdvice = response
                    
                    // Track generation for App Store rating prompt
                    ReviewManager.shared.trackOutfitGeneration()
                    
                    let fmt = DateFormatter()
                    fmt.dateFormat = "yyyy-MM-dd"
                    let todayStr = fmt.string(from: Date())
                    
                    // Cache response
                    if let encoded = try? JSONEncoder().encode(response) {
                        UserDefaults.standard.set(encoded, forKey: "cachedAIClothingAdvice")
                        UserDefaults.standard.set(todayStr, forKey: "cachedAIClothingAdviceDate")
                    }
                    
                    // Increment count
                    if force {
                        let lastDateString = UserDefaults.standard.string(forKey: "outfitCreationsLastDate") ?? ""
                        var count = UserDefaults.standard.integer(forKey: "outfitCreationsCount_today")
                        if lastDateString == todayStr {
                            count += 1
                        } else {
                            count = 1
                        }
                        UserDefaults.standard.set(todayStr, forKey: "outfitCreationsLastDate")
                        UserDefaults.standard.set(count, forKey: "outfitCreationsCount_today")
                    }
                }
            } catch {
                self.aiClothingError = error.localizedDescription
            }
            self.isAIClothingLoading = false
        }
    }
}
