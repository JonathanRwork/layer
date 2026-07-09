import SwiftUI

struct WelcomeHeaderView: View {
    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 11 {
            return "Guten Morgen!".localized
        } else if hour < 18 {
            return "Guten Tag!".localized
        } else {
            return "Guten Abend!".localized
        }
    }
    
    private var currentFormattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = LanguageManager.shared.locale
        formatter.dateFormat = "EEEE, d. MMMM"
        return formatter.string(from: Date())
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingText)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(currentFormattedDate)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 5)
    }
}
