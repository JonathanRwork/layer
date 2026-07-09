import Foundation
import Combine
import UserNotifications
import StoreKit

class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    
    @Published var hasPermission = false
    
    override private init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        checkPermission()
    }
    
    func checkPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.hasPermission = settings.authorizationStatus == .authorized
            }
        }
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                self.hasPermission = granted
                if granted {
                    self.scheduleDailyMorningNotification()
                }
            }
        }
    }
    
    func scheduleDailyMorningNotification() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["dailyMorningOutfit"])
        
        let content = UNMutableNotificationContent()
        
        let isEnglish = LanguageManager.shared.selectedLanguage == .english
        
        content.title = isEnglish ? "Good Morning! 🌤️" : "Guten Morgen! 🌤️"
        content.body = isEnglish ? "Your perfect outfit for today's weather is ready. Check it out!" : "Dein perfektes Outfit für das heutige Wetter wartet auf dich. Schau rein!"
        content.sound = .default
        
        // Schedule for 07:30 AM every day
        var dateComponents = DateComponents()
        dateComponents.hour = 7
        dateComponents.minute = 30
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "dailyMorningOutfit", content: content, trigger: trigger)
        
        center.add(request) { error in
            if let error = error {
                print("Error scheduling notification: \(error.localizedDescription)")
            } else {
                print("Morning notification scheduled for 07:30 AM")
            }
        }
    }
    
    // Allows notifications to show even when the app is in the foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
