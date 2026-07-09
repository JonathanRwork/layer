import SwiftUI

struct AtmosphereOverlay: View {
    var body: some View {
        ZStack { 
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.15), .clear], center: .center, startRadius: 0, endRadius: 300))
                .offset(x: -150, y: -250)
            
            Circle()
                .fill(RadialGradient(colors: [.blue.opacity(0.1), .clear], center: .center, startRadius: 0, endRadius: 400))
                .offset(x: 150, y: 300) 
        }
        .ignoresSafeArea()
    }
}
