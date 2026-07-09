import SwiftUI

struct WeatherOrbitVisual: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var timeTravelStore: TimeTravelStore
    
    @State private var pulse: CGFloat = 1.0
    @State private var cloudOffset: CGFloat = 0.0
    @State private var starScale: CGFloat = 1.0
    @State private var raindropOffsets: [CGFloat] = [0, 10, 25, 5, 18, 30]
    @State private var boltVisible = false
    @State private var isDragging = false
    
    private let hapticGenerator = UIImpactFeedbackGenerator(style: .light)
    
    private var activeHour: Int {
        viewModel.activeHour(offset: timeTravelStore.offset)
    }
    
    private var isDay: Bool {
        activeHour >= 6 && activeHour < 20
    }
    
    private var maxHours: Double {
        24.0
    }
    
    private var progress: Double {
        if let offset = timeTravelStore.offset {
            return Swift.max(0.0, Swift.min(1.0, offset / maxHours))
        }
        return 0.0
    }
    
    private var orbitAngle: Double {
        Double.pi - (progress * Double.pi)
    }
    
    private var activeIcon: String {
        viewModel.activeIcon(offset: timeTravelStore.offset)
    }
    
    var body: some View {
        VStack {
            ZStack {
                Path { path in
                    let center = CGPoint(x: 160, y: 120)
                    let radius: CGFloat = 100
                    path.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .radians(.pi),
                        endAngle: .radians(0),
                        clockwise: false
                    )
                }
                .stroke(
                    Color.white.opacity(0.25),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 6])
                )
                
                Text("Jetzt")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .position(x: 60, y: 135)
                
                Text("24h")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .position(x: 260, y: 135)
                
                VStack(spacing: 4) {
                    if timeTravelStore.offset != nil {
                        let displayTime = viewModel.activeHourAndMinute(offset: timeTravelStore.offset)
                        Text(String(format: "%02d:%02d Uhr", displayTime.hour, displayTime.minute))
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.black.opacity(0.45))
                                    
                                    SketchyRectangle(wobble: 0.8, overshoot: 2)
                                        .stroke(Color.white.sketchTinted().opacity(0.25), lineWidth: 1.0)
                                }
                            )
                    }
                    
                    let temp = viewModel.activeTemperature(offset: timeTravelStore.offset)
                    Text("\(String(format: "%.0f", temp))°")
                        .font(.system(size: 46, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.4), radius: 2)
                    
                    weatherEmoji
                }
                .position(x: 160, y: 105)
                
                let radius: CGFloat = 100
                let x = 160 + radius * cos(orbitAngle)
                let y = 120 - radius * sin(orbitAngle)
                
                Group {
                    if isDay {
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [.orange, .yellow.opacity(0.25), .clear], center: .center, startRadius: 0, endRadius: 32))
                                .frame(width: 64, height: 64)
                                .scaleEffect(pulse)
                            
                            Image(systemName: "sun.max.fill")
                                .symbolRenderingMode(.multicolor)
                                .font(.system(size: 38, weight: .semibold))
                        }
                    } else {
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [.yellow.opacity(0.35), .blue.opacity(0.1), .clear], center: .center, startRadius: 0, endRadius: 28))
                                .frame(width: 56, height: 56)
                                .scaleEffect(pulse)
                            
                            Image(systemName: "moon.stars.fill")
                                .symbolRenderingMode(.multicolor)
                                .font(.system(size: 32, weight: .semibold))
                        }
                    }
                }
                .position(x: x, y: y)
                .shadow(color: isDay ? .orange.opacity(0.4) : .yellow.opacity(0.2), radius: 8)
            }
            .frame(width: 320, height: 180)
            .coordinateSpace(name: "orbit")
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("orbit"))
                    .onChanged { gesture in
                        let radius: CGFloat = 100
                        let currentX = 160 + radius * cos(orbitAngle)
                        let currentY = 120 - radius * sin(orbitAngle)
                        
                        let start = gesture.startLocation
                        let dist = sqrt(pow(start.x - currentX, 2) + pow(start.y - currentY, 2))
                        
                        guard dist < 50 || isDragging else { return }
                        
                        let center = CGPoint(x: 160, y: 120)
                        let touch = gesture.location
                        
                        let dx = touch.x - center.x
                        let dy = center.y - touch.y
                        
                        guard dy >= -30 else { return }
                        
                        if !isDragging {
                            isDragging = true
                            timeTravelStore.isDragging = true
                            hapticGenerator.prepare()
                        }
                        
                        var angle = atan2(dy, dx)
                        if angle < 0 {
                            if dx >= 0 {
                                angle = 0
                            } else {
                                angle = .pi
                            }
                        }
                        let clampedAngle = Swift.max(0.0, Swift.min(Double.pi, angle))
                        let normalizedProgress = 1.0 - (clampedAngle / Double.pi)
                        let rawOffset = normalizedProgress * maxHours
                        let offset = (rawOffset * 4.0).rounded() / 4.0
                        
                        let oldOffset = timeTravelStore.offset
                        if let old = oldOffset, old != offset {
                            hapticGenerator.impactOccurred(intensity: 0.6)
                        }
                        
                        timeTravelStore.offset = offset
                    }
                    .onEnded { _ in
                        isDragging = false
                        timeTravelStore.isDragging = false
                    }
            )
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                pulse = 1.15
            }
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                cloudOffset = 15.0
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                starScale = 1.2
            }
            
            Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                Task { @MainActor in
                    for i in 0..<raindropOffsets.count {
                        raindropOffsets[i] += 2.0
                        if raindropOffsets[i] > 60 {
                            raindropOffsets[i] = 0
                        }
                    }
                }
            }
            
            Timer.scheduledTimer(withTimeInterval: 3.5, repeats: true) { _ in
                Task { @MainActor in
                    let activeIcon = viewModel.activeIcon(offset: timeTravelStore.offset).lowercased()
                    if activeIcon.contains("bolt") || activeIcon.contains("thunder") {
                        flashLightning()
                    }
                }
            }
        }
    }
    
    private func flashLightning() {
        Task {
            boltVisible = true
            try? await Task.sleep(nanoseconds: 100_000_000)
            boltVisible = false
            try? await Task.sleep(nanoseconds: 80_000_000)
            boltVisible = true
            try? await Task.sleep(nanoseconds: 200_000_000)
            boltVisible = false
        }
    }
    
    @ViewBuilder
    private var weatherEmoji: some View {
        let icon = activeIcon.lowercased()
        if icon.contains("bolt") || icon.contains("thunder") {
            Text("🌩️")
                .font(.system(size: 44))
        } else if icon.contains("rain") || icon.contains("drop") || icon.contains("drizzle") {
            Text("🌧️")
                .font(.system(size: 44))
        } else if icon.contains("cloud") {
            Text("☁️")
                .font(.system(size: 44))
        } else {
            Text(isDay ? "☀️" : "🌙")
                .font(.system(size: 44))
        }
    }
}
