import SwiftUI

// MARK: - Sketch Style Manager for Customization
class SketchStyleManager {
    static let shared = SketchStyleManager()
    
    // Seeded random factors generated on app opening (launch)
    let launchWobbleFactor: CGFloat
    let launchOvershootFactor: CGFloat
    let launchColorTint: Color
    
    // Factors updated dynamically based on weather
    var weatherWobbleFactor: CGFloat = 1.0
    var weatherOvershootFactor: CGFloat = 0.0
    var weatherColorTheme: Color? = nil
    
    init() {
        // Generates small random changes on app start (randomization of shape)
        self.launchWobbleFactor = CGFloat.random(in: 0.82...1.32)
        self.launchOvershootFactor = CGFloat.random(in: -1.8...2.2)
        
        // Pick a random launch color tone that differs on every launch (pastel / neon / wobbly character)
        let colors: [Color] = [
            .orange, .yellow, .cyan, .blue, .purple, .pink, .green, .mint, .indigo
        ]
        self.launchColorTint = colors.randomElement() ?? .cyan
    }
    
    func updateWeather(iconName: String, temperature: Double) {
        // Map weather state to color and form dynamics
        let name = iconName.lowercased()
        
        if name.contains("sun") || name.contains("clear") {
            // Sunny weather: bright warm colors, smoother lines
            weatherColorTheme = temperature > 25 ? .orange : .yellow
            weatherWobbleFactor = 0.85
            weatherOvershootFactor = -1.0
        } else if name.contains("rain") || name.contains("drizzle") || name.contains("storm") {
            // Rainy/stormy: moody colors, chaotic/wobbly lines
            weatherColorTheme = .purple
            weatherWobbleFactor = 1.35
            weatherOvershootFactor = 2.0
        } else if name.contains("snow") || name.contains("ice") || temperature < 8 {
            // Cold/snowy: icy blue, sharp/standard lines
            weatherColorTheme = .cyan
            weatherWobbleFactor = 1.05
            weatherOvershootFactor = 0.5
        } else {
            // Cloudy/default: mint/teal, balanced
            weatherColorTheme = .mint
            weatherWobbleFactor = 1.0
            weatherOvershootFactor = 0.0
        }
    }
    
    // Resolves outline color combining launch tint and weather theme
    func resolvedColor(baseColor: Color) -> Color {
        let themeColor = weatherColorTheme ?? launchColorTint
        
        // If the baseColor is neutral (.white, .clear or very close to white/gray),
        // we can fully tint it with our dynamic theme.
        if baseColor == .white {
            return themeColor
        }
        
        return baseColor
    }
}

extension Color {
    func sketchTinted() -> Color {
        SketchStyleManager.shared.resolvedColor(baseColor: self)
    }
}

// MARK: - Drawing Helper
func sketchyLine(from: CGPoint, to: CGPoint, wobble: CGFloat = 1.5, frequency: CGFloat = 6.0) -> Path {
    var path = Path()
    path.move(to: from)
    
    let dx = to.x - from.x
    let dy = to.y - from.y
    let len = sqrt(dx*dx + dy*dy)
    
    let manager = SketchStyleManager.shared
    let dynamicWobble = wobble * manager.launchWobbleFactor * manager.weatherWobbleFactor
    let dynamicFrequency = frequency * (1.0 + (manager.launchWobbleFactor - 1.0) * 0.25)
    
    if len > 0 {
        let steps = max(2, Int(len / 10))
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps)
            let px = from.x + dx * t
            let py = from.y + dy * t
            
            // Perpendicular vector
            let perpX = -dy / len
            let perpY = dx / len
            
            // Stable wobble using sine/cosine
            let wobbleVal = sin(t * .pi * dynamicFrequency) * dynamicWobble + cos(t * .pi * dynamicFrequency * 2.3) * (dynamicWobble * 0.4)
            
            path.addLine(to: CGPoint(x: px + perpX * wobbleVal, y: py + perpY * wobbleVal))
        }
    }
    path.addLine(to: to)
    return path
}

// MARK: - Sketched Shapes
struct SketchyRectangle: Shape {
    var wobble: CGFloat = 1.5
    var overshoot: CGFloat = 8.0
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let x1 = rect.minX
        let x2 = rect.maxX
        let y1 = rect.minY
        let y2 = rect.maxY
        
        let manager = SketchStyleManager.shared
        let dynamicWobble = wobble * manager.launchWobbleFactor * manager.weatherWobbleFactor
        let dynamicOvershoot = overshoot + manager.launchOvershootFactor + manager.weatherOvershootFactor
        
        // Top line (left to right)
        path.addPath(sketchyLine(from: CGPoint(x: x1 - dynamicOvershoot, y: y1), to: CGPoint(x: x2 + dynamicOvershoot, y: y1), wobble: dynamicWobble))
        // Right line (top to bottom)
        path.addPath(sketchyLine(from: CGPoint(x: x2, y: y1 - dynamicOvershoot), to: CGPoint(x: x2, y: y2 + dynamicOvershoot), wobble: dynamicWobble))
        // Bottom line (right to left)
        path.addPath(sketchyLine(from: CGPoint(x: x2 + dynamicOvershoot, y: y2), to: CGPoint(x: x1 - dynamicOvershoot, y: y2), wobble: dynamicWobble))
        // Left line (bottom to top)
        path.addPath(sketchyLine(from: CGPoint(x: x1, y: y2 + dynamicOvershoot), to: CGPoint(x: x1, y: y1 - dynamicOvershoot), wobble: dynamicWobble))
        
        return path
    }
}

struct SketchyCircle: Shape {
    var wobble: CGFloat = 2.0
    var frequency: CGFloat = 8.0
    var overlap: CGFloat = 0.15 // Overlap ratio (0.0 to 1.0)
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width / 2
        let ry = rect.height / 2
        
        let manager = SketchStyleManager.shared
        let dynamicWobble = wobble * manager.launchWobbleFactor * manager.weatherWobbleFactor
        let dynamicFrequency = frequency * (1.0 + (manager.launchWobbleFactor - 1.0) * 0.25)
        
        let steps = 40
        let totalSteps = Int(Double(steps) * (1.0 + overlap))
        
        for i in 0...totalSteps {
            let angle = (CGFloat(i) / CGFloat(steps)) * 2.0 * .pi
            let cosA = cos(angle)
            let sinA = sin(angle)
            
            let t = CGFloat(i) / CGFloat(steps)
            let wobbleVal = sin(t * .pi * dynamicFrequency) * dynamicWobble + cos(t * .pi * dynamicFrequency * 2.5) * (dynamicWobble * 0.3)
            
            let px = cx + (rx + wobbleVal) * cosA
            let py = cy + (ry + wobbleVal) * sinA
            
            if i == 0 {
                path.move(to: CGPoint(x: px, y: py))
            } else {
                path.addLine(to: CGPoint(x: px, y: py))
            }
        }
        
        return path
    }
}

// MARK: - Sketched Card Modifier
struct SketchedCardModifier: ViewModifier {
    var paddingValue: CGFloat = 16
    var accentColor: Color = .white
    var hasBackground: Bool = true
    
    func body(content: Content) -> some View {
        let tintedAccent = accentColor.sketchTinted()
        return content
            .padding(paddingValue)
            .background(
                ZStack {
                    if hasBackground {
                        // Dark paper slate
                        Rectangle()
                            .fill(Color(white: 0.08).opacity(0.68))
                    }
                    
                    // Sketched outline 1
                    SketchyRectangle(wobble: 1.5, overshoot: 7)
                         .stroke(tintedAccent.opacity(0.28), lineWidth: 1.5)
                    
                    // Sketched outline 2 (offset)
                    SketchyRectangle(wobble: 1.0, overshoot: 9)
                         .stroke(tintedAccent.opacity(0.14), lineWidth: 1.0)
                         .offset(x: 1.2, y: -1.2)
                }
                .drawingGroup()
            )
    }
}

extension View {
    func sketchedCard(padding: CGFloat = 16, accentColor: Color = .white, hasBackground: Bool = true) -> some View {
        self.modifier(SketchedCardModifier(paddingValue: padding, accentColor: accentColor, hasBackground: hasBackground))
    }
}

// MARK: - Hand-Drawn Background Drawings

struct HomeSketchBackground: View {
    @State private var orb1Offset = CGSize(width: -25, height: -40)
    @State private var orb2Offset = CGSize(width: 35, height: 60)
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            
            ZStack {
                // Echte weiche Kreise mit sehr geringer Deckkraft
                Circle()
                    .fill(Color.white.opacity(0.015))
                    .frame(width: w * 0.6)
                    .position(x: w * 0.85, y: h * 0.25)
                    .offset(orb1Offset)
                
                Circle()
                    .fill(Color.white.opacity(0.012))
                    .frame(width: w * 0.8)
                    .position(x: w * 0.15, y: h * 0.7)
                    .offset(orb2Offset)
            }
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 14)
                    .repeatForever(autoreverses: true)
                ) {
                    orb1Offset = CGSize(width: 25, height: 30)
                }
                withAnimation(
                    .easeInOut(duration: 18)
                    .repeatForever(autoreverses: true)
                ) {
                    orb2Offset = CGSize(width: -35, height: -50)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct WeatherSketchBackground: View {
    @State private var orb1Offset = CGSize(width: 30, height: -20)
    @State private var orb2Offset = CGSize(width: -30, height: 30)
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.012))
                    .frame(width: w * 0.7)
                    .position(x: w * 0.25, y: h * 0.3)
                    .offset(orb1Offset)
                
                Circle()
                    .fill(Color.white.opacity(0.01))
                    .frame(width: w * 0.9)
                    .position(x: w * 0.75, y: h * 0.65)
                    .offset(orb2Offset)
            }
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 16)
                    .repeatForever(autoreverses: true)
                ) {
                    orb1Offset = CGSize(width: -30, height: 20)
                }
                withAnimation(
                    .easeInOut(duration: 20)
                    .repeatForever(autoreverses: true)
                ) {
                    orb2Offset = CGSize(width: 30, height: -30)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct WardrobeSketchBackground: View {
    @State private var orb1Offset = CGSize(width: -60, height: 40)
    @State private var orb2Offset = CGSize(width: 80, height: -80)
    @State private var orb3Offset = CGSize(width: -50, height: -60)
    @State private var animateParticles = false
    
    var body: some View {
        ZStack {
            // Dark elegant background
            Color.clear
                .ignoresSafeArea()
            
            // Glowing atmospheric auroras
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                
                ZStack {
                    // Deep Purple Aura
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: "5A189A").opacity(0.24), .clear], center: .center, startRadius: 0, endRadius: w * 0.45))
                        .frame(width: w * 0.9, height: w * 0.9)
                        .position(x: w * 0.8, y: h * 0.2)
                        .offset(orb1Offset)
                        .blur(radius: 40)
                    
                    // Teal Aura
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: "00B4D8").opacity(0.18), .clear], center: .center, startRadius: 0, endRadius: w * 0.5))
                        .frame(width: w * 1.0, height: w * 1.0)
                        .position(x: w * 0.1, y: h * 0.75)
                        .offset(orb2Offset)
                        .blur(radius: 50)
                    
                    // Emerald / Green Aura
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: "40916C").opacity(0.12), .clear], center: .center, startRadius: 0, endRadius: w * 0.45))
                        .frame(width: w * 0.8, height: w * 0.8)
                        .position(x: w * 0.5, y: h * 0.45)
                        .offset(orb3Offset)
                        .blur(radius: 45)
                }
            }
            .ignoresSafeArea()
            
            // Blueprint Sketched Grid Overlay
            GridOverlayView()
                .opacity(0.045)
                .ignoresSafeArea()
            
            // Floating sketched particles (hangers, stars, etc.)
            FloatingParticlesView(animate: $animateParticles)
                .ignoresSafeArea()
        }
        .onAppear {
            animateParticles = true
            withAnimation(.easeInOut(duration: 12.0).repeatForever(autoreverses: true)) {
                orb1Offset = CGSize(width: 60, height: -40)
            }
            withAnimation(.easeInOut(duration: 15.0).repeatForever(autoreverses: true)) {
                orb2Offset = CGSize(width: -80, height: 80)
            }
            withAnimation(.easeInOut(duration: 10.0).repeatForever(autoreverses: true)) {
                orb3Offset = CGSize(width: 50, height: 60)
            }
        }
    }
}

struct GridOverlayView: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let step: CGFloat = 32
            
            Path { path in
                // Horizontal lines
                var y: CGFloat = 0
                while y < h {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: w, y: y))
                    y += step
                }
                
                // Vertical lines
                var x: CGFloat = 0
                while x < w {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: h))
                    x += step
                }
            }
            .stroke(Color.white, lineWidth: 0.5)
        }
    }
}

struct FloatingParticlesView: View {
    @Binding var animate: Bool
    let icons = ["hanger", "tshirt", "shoeprints.fill", "sparkles", "tag", "sunglasses", "crown"]
    
    struct ParticleItem: Identifiable {
        let id = UUID()
        let iconName: String
        let startX: CGFloat
        let scale: CGFloat
        let duration: Double
        let delay: Double
    }
    
    @State private var particles: [ParticleItem] = []
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            
            ZStack {
                ForEach(particles) { particle in
                    ParticleAnimationView(
                        iconName: particle.iconName,
                        startX: particle.startX,
                        scale: particle.scale,
                        duration: particle.duration,
                        delay: particle.delay,
                        screenHeight: h,
                        animate: animate
                    )
                }
            }
            .onAppear {
                if particles.isEmpty {
                    particles = (0..<10).map { index in
                        ParticleItem(
                            iconName: icons[index % icons.count],
                            startX: CGFloat.random(in: 20...(w - 20)),
                            scale: CGFloat.random(in: 0.6...1.2),
                            duration: Double.random(in: 25...38),
                            delay: Double(index) * 2.5
                        )
                    }
                }
            }
        }
    }
}

struct ParticleAnimationView: View {
    let iconName: String
    let startX: CGFloat
    let scale: CGFloat
    let duration: Double
    let delay: Double
    let screenHeight: CGFloat
    let animate: Bool
    
    @State private var offsetVal: CGFloat = 1.15
    @State private var rotateAngle: Double = 0.0
    @State private var opacityVal: Double = 0.0
    
    var body: some View {
        SketchedIcon(name: iconName, color: .white.opacity(0.12), size: 24)
            .scaleEffect(scale)
            .rotationEffect(.degrees(rotateAngle))
            .opacity(opacityVal)
            .position(x: startX, y: screenHeight * offsetVal)
            .onAppear {
                setupAndStart()
            }
    }
    
    private func setupAndStart() {
        rotateAngle = Double.random(in: -45...45)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                offsetVal = -0.15
            }
            
            withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                rotateAngle = rotateAngle + 360
            }
            
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                opacityVal = 0.4
            }
        }
    }
}


struct AccountSketchBackground: View {
    @State private var orb1Offset = CGSize(width: -15, height: -15)
    @State private var orb2Offset = CGSize(width: 15, height: 15)
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.016))
                    .frame(width: w * 0.75)
                    .position(x: w * 0.5, y: h * 0.4)
                    .offset(orb1Offset)
                
                Circle()
                    .fill(Color.white.opacity(0.01))
                    .frame(width: w * 0.85)
                    .position(x: w * 0.5, y: h * 0.4)
                    .offset(orb2Offset)
            }
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 18)
                    .repeatForever(autoreverses: true)
                ) {
                    orb1Offset = CGSize(width: 15, height: 15)
                }
                withAnimation(
                    .easeInOut(duration: 21)
                    .repeatForever(autoreverses: true)
                ) {
                    orb2Offset = CGSize(width: -15, height: -15)
                }
            }
        }
        .ignoresSafeArea()
    }
}
