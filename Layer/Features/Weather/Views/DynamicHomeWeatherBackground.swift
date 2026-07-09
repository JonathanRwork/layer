import SwiftUI

struct DynamicHomeWeatherBackground: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var timeTravelStore: TimeTravelStore
    
    @State private var orb1Offset = CGSize.zero
    @State private var orb2Offset = CGSize.zero
    @State private var orb3Offset = CGSize.zero
    @State private var orb4Offset = CGSize.zero
    
    @State private var orb1Scale: CGFloat = 1.0
    @State private var orb2Scale: CGFloat = 1.0
    @State private var orb3Scale: CGFloat = 1.0
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: currentColors,
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .animation(timeTravelStore.isDragging ? .linear(duration: 0.12) : .spring(response: 0.35, dampingFraction: 0.85), value: currentColors)
            
            GeometryReader { geo in
                let width = geo.size.width
                let height = geo.size.height
                
                ZStack {
                    Circle()
                        .fill(currentColors.first?.opacity(0.38) ?? .cyan.opacity(0.3))
                        .frame(width: width * 0.75, height: width * 0.75)
                        .offset(orb1Offset)
                        .scaleEffect(orb1Scale)
                        .blur(radius: 75)
                    
                    Circle()
                        .fill(currentColors.last?.opacity(0.32) ?? .pink.opacity(0.25))
                        .frame(width: width * 0.85, height: width * 0.85)
                        .offset(orb2Offset)
                        .scaleEffect(orb2Scale)
                        .blur(radius: 85)
                    
                    Circle()
                        .fill((currentColors.count > 1 ? currentColors[1] : .purple).opacity(0.28))
                        .frame(width: width * 0.65, height: width * 0.65)
                        .offset(orb3Offset)
                        .scaleEffect(orb3Scale)
                        .blur(radius: 65)
                    
                    Circle()
                        .fill(Color.white.opacity(0.12))
                        .frame(width: width * 0.45, height: width * 0.45)
                        .offset(orb4Offset)
                        .blur(radius: 55)
                }
                .onAppear {
                    startOrbAnimations(width: width, height: height)
                }
            }
            .ignoresSafeArea()
        }
        .ignoresSafeArea()
    }
    
    private func startOrbAnimations(width: CGFloat, height: CGFloat) {
        let randomOffset = { (w: CGFloat, h: CGFloat) -> CGSize in
            CGSize(
                width: CGFloat.random(in: -w * 0.4...w * 0.4),
                height: CGFloat.random(in: -h * 0.4...h * 0.4)
            )
        }
        
        withAnimation(
            .easeInOut(duration: Double.random(in: 14.0...20.0))
            .repeatForever(autoreverses: true)
        ) {
            orb1Offset = randomOffset(width, height)
            orb1Scale = CGFloat.random(in: 0.85...1.2)
        }
        
        withAnimation(
            .easeInOut(duration: Double.random(in: 16.0...24.0))
            .repeatForever(autoreverses: true)
        ) {
            orb2Offset = randomOffset(width, height)
            orb2Scale = CGFloat.random(in: 0.8...1.15)
        }
        
        withAnimation(
            .easeInOut(duration: Double.random(in: 12.0...18.0))
            .repeatForever(autoreverses: true)
        ) {
            orb3Offset = randomOffset(width, height)
            orb3Scale = CGFloat.random(in: 0.9...1.25)
        }
        
        withAnimation(
            .easeInOut(duration: Double.random(in: 18.0...26.0))
            .repeatForever(autoreverses: true)
        ) {
            orb4Offset = randomOffset(width, height)
        }
    }
    
    private var currentColors: [Color] {
        let hour = viewModel.activeHourDouble(offset: timeTravelStore.offset)
        let temp = viewModel.activeTemperature(offset: timeTravelStore.offset)
        let icon = viewModel.activeIcon(offset: timeTravelStore.offset).lowercased()
        
        let dayColors: [Color]
        if icon.contains("bolt") || icon.contains("thunder") {
            dayColors = [Color(hex: "2B2D42"), Color(hex: "8D99AE"), Color(hex: "3D5A80")]
        } else if icon.contains("rain") || icon.contains("drop") || icon.contains("drizzle") {
            dayColors = [Color(hex: "4B79A1"), Color(hex: "283E51"), Color(hex: "1E272C")]
        } else if icon.contains("cloud") {
            dayColors = [Color(hex: "3A6073"), Color(hex: "3A7BD5"), Color(hex: "D9E2EC")]
        } else {
            if temp >= 30.0 {
                dayColors = [Color(hex: "C31432"), Color(hex: "F12711"), Color(hex: "F5AF19")]
            } else if temp >= 20.0 {
                dayColors = [Color(hex: "F857A6"), Color(hex: "FF5858"), Color(hex: "FFC371")]
            } else if temp >= 10.0 {
                dayColors = [Color(hex: "2193b0"), Color(hex: "6dd5ed"), Color(hex: "ECE9E6")]
            } else {
                dayColors = [Color(hex: "2c3e50"), Color(hex: "3498db"), Color(hex: "ECF0F1")]
            }
        }
        
        let nightColors: [Color]
        if icon.contains("bolt") || icon.contains("thunder") {
            nightColors = [Color(hex: "0D0C1D"), Color(hex: "1F1C2C"), Color(hex: "3B3846")]
        } else if icon.contains("rain") || icon.contains("drop") || icon.contains("drizzle") {
            nightColors = [Color(hex: "0B132B"), Color(hex: "1C2541"), Color(hex: "3A506B")]
        } else if icon.contains("cloud") {
            nightColors = [Color(hex: "111827"), Color(hex: "1F2937"), Color(hex: "4B5563")]
        } else {
            nightColors = [Color(hex: "020208"), Color(hex: "0B0C10"), Color(hex: "1F2833")]
        }
        
        let sunriseColors = getSunriseColors(for: icon)
        let sunsetColors = getSunsetColors(for: icon)
        
        if hour >= 4.0 && hour < 5.0 {
            let progress = hour - 4.0
            return blendGradients(from: nightColors, to: sunriseColors, progress: progress)
        } else if hour >= 5.0 && hour < 6.0 {
            let progress = hour - 5.0
            return blendGradients(from: sunriseColors, to: dayColors, progress: progress)
        } else if hour >= 6.0 && hour < 18.0 {
            return dayColors
        } else if hour >= 18.0 && hour < 19.0 {
            let progress = hour - 18.0
            return blendGradients(from: dayColors, to: sunsetColors, progress: progress)
        } else if hour >= 19.0 && hour < 20.0 {
            let progress = hour - 19.0
            return blendGradients(from: sunsetColors, to: nightColors, progress: progress)
        } else {
            return nightColors
        }
    }
    
    private func blendGradients(from colors1: [Color], to colors2: [Color], progress: Double) -> [Color] {
        let count = Swift.min(colors1.count, colors2.count)
        guard count > 0 else { return colors1 }
        return (0..<count).map { idx in
            colors1[idx].blend(with: colors2[idx], progress: progress)
        }
    }
    
    private func getSunriseColors(for icon: String) -> [Color] {
        let base = [Color(hex: "1A1B35"), Color(hex: "5E3E6C"), Color(hex: "FF7E5F")]
        if icon.contains("bolt") || icon.contains("thunder") || icon.contains("rain") || icon.contains("drop") || icon.contains("drizzle") || icon.contains("cloud") {
            let overcast = [Color(hex: "2C3040"), Color(hex: "3F455A"), Color(hex: "525A75")]
            return (0..<3).map { base[$0].blend(with: overcast[$0], progress: 0.5) }
        }
        return base
    }
    
    private func getSunsetColors(for icon: String) -> [Color] {
        let base = [Color(hex: "0F2027"), Color(hex: "5B2C6F"), Color(hex: "FF8C00")]
        if icon.contains("bolt") || icon.contains("thunder") || icon.contains("rain") || icon.contains("drop") || icon.contains("drizzle") || icon.contains("cloud") {
            let overcast = [Color(hex: "1E222D"), Color(hex: "2D3244"), Color(hex: "3C425A")]
            return (0..<3).map { base[$0].blend(with: overcast[$0], progress: 0.5) }
        }
        return base
    }
}
