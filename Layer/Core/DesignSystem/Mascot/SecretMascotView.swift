import SwiftUI

enum MascotEdge: CaseIterable {
    case left, right, bottom, top
}

struct SecretMascotView: View {
    var viewModel: WeatherViewModel? = nil
    var selectedTab: Int? = nil
    var screenSize: CGSize = CGSize(width: 375, height: 812)
    var isStatic: Bool = false
    
    // Shared outfit generated once per process launch
    static var currentOutfit: MascotOutfit = MascotOutfit.generateRandom()
    
    @State private var offset: CGFloat = 0
    @State private var blink = false
    @State private var wink = false
    @State private var waveAngle: Double = 60.0
    @State private var isJumping = false
    @State private var jumpOffset: CGFloat = 0
    @State private var bodyScaleY: CGFloat = 1.0
    @State private var bodyScaleX: CGFloat = 1.0
    @State private var shadowScale: CGFloat = 1.0
    @State private var shadowOpacity: Double = 0.2
    
    // Walking AI positioning state
    @State private var currentX: CGFloat = -60.0
    @State private var currentY: CGFloat = 400.0
    @State private var isWalking = false
    @State private var isFacingLeft = false
    @State private var walkCycle: CGFloat = 0.0
    @State private var scale: CGFloat = 1.0
    @State private var rotationAngle: Double = 0.0
    @State private var currentEdge: MascotEdge = .left
    
    // Cooldown state after tap
    @State private var cooldownWorkItem: DispatchWorkItem? = nil
    @State private var isMascotHiddenAfterTap = false
    @State private var tabAtTapTime: Int? = nil
    
    @AppStorage("outfitStylePreference") private var outfitStylePreference: String = "Regular"
    
    private var outfit: MascotOutfit {
        SecretMascotView.currentOutfit
    }
    
    private var resolvedCapColor: Color {
        switch outfitStylePreference {
        case "Slim-Fit":
            return Color(red: 0.95, green: 0.6, blue: 0.75) // candy pink
        case "Baggy":
            return Color(red: 0.95, green: 0.8, blue: 0.3) // mustard yellow
        case "Oversized":
            return Color(red: 0.55, green: 0.55, blue: 0.95) // lavender
        default:
            return outfit.baseCapColor // regular
        }
    }
    
    private var activeIcon: String {
        viewModel?.activeIcon() ?? "sun.max"
    }
    
    private var temperature: Double {
        viewModel?.activeTemperature() ?? 20.0
    }
    
    private var isRainy: Bool {
        let icon = activeIcon.lowercased()
        return icon.contains("rain") || icon.contains("drizzle") || icon.contains("bolt") || icon.contains("drop")
    }
    
    private var isCold: Bool {
        temperature < 14.0
    }
    
    private var isHot: Bool {
        temperature > 23.0
    }
    
    init(viewModel: WeatherViewModel? = nil, selectedTab: Int? = nil, screenSize: CGSize = CGSize(width: 375, height: 812), isStatic: Bool = false) {
        self.viewModel = viewModel
        self.selectedTab = selectedTab
        self.screenSize = screenSize
        self.isStatic = isStatic
    }
    
    private var renderedDrawing: some View {
        MascotDrawingView(
            outfit: outfit,
            resolvedCapColor: resolvedCapColor,
            isJumping: isJumping,
            isWalking: isWalking,
            walkCycle: walkCycle,
            isRainy: isRainy,
            isCold: isCold,
            isHot: isHot,
            blink: blink,
            wink: wink,
            waveAngle: waveAngle,
            bodyScaleX: bodyScaleX,
            bodyScaleY: bodyScaleY,
            shadowOpacity: shadowOpacity,
            shadowScale: shadowScale,
            jumpOffset: jumpOffset,
            offset: offset
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if !isStatic {
                handleTap()
            }
        }
        .scaleEffect(x: isFacingLeft ? -scale : scale, y: scale)
        .rotationEffect(.degrees(rotationAngle))
    }
    
    public var body: some View {
        Group {
            if isStatic {
                renderedDrawing
            } else {
                renderedDrawing
                    .position(x: currentX, y: currentY)
                    .onChange(of: selectedTab) {
                        handleTabChange()
                    }
            }
        }
        .onAppear {
            // Waving animation loop (smooth and continuous swings)
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                waveAngle = 110.0
            }
            
            // Gentle idle sway/bobbing
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                offset = 2.5
            }
            
            // Random blinking and winking timer loop
            Timer.scheduledTimer(withTimeInterval: 4.2, repeats: true) { _ in
                let isWinkChance = Double.random(in: 0...1) < 0.22
                if isWinkChance {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        wink = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            wink = false
                        }
                    }
                } else {
                    withAnimation(.easeInOut(duration: 0.12)) {
                        blink = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        withAnimation(.easeInOut(duration: 0.12)) {
                            blink = false
                        }
                    }
                }
            }
            
            // Initial walk-in entrance for AI mascot
            if !isStatic {
                currentX = -60.0
                currentY = screenSize.height / 2
                currentEdge = .left
                rotationAngle = 90.0
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    handleTabChange()
                }
            }
        }
    }
    
    func rotationForEdge(_ edge: MascotEdge) -> Double {
        switch edge {
        case .left:   return 90.0
        case .right:  return -90.0
        case .bottom: return 0.0
        case .top:    return 180.0
        }
    }
    
    func adjacentEdges(to edge: MascotEdge) -> [MascotEdge] {
        switch edge {
        case .left, .right:
            return [.bottom, .top]
        case .bottom, .top:
            return [.left, .right]
        }
    }
    
    func sharedCorner(edge1: MascotEdge, edge2: MascotEdge, screenSize: CGSize) -> CGPoint {
        let leftX: CGFloat = 35
        let rightX: CGFloat = screenSize.width - 35
        let topY: CGFloat = 90
        let bottomY: CGFloat = screenSize.height - 160
        
        switch (edge1, edge2) {
        case (.left, .bottom), (.bottom, .left):
            return CGPoint(x: leftX, y: bottomY)
        case (.left, .top), (.top, .left):
            return CGPoint(x: leftX, y: topY)
        case (.right, .bottom), (.bottom, .right):
            return CGPoint(x: rightX, y: bottomY)
        case (.right, .top), (.top, .right):
            return CGPoint(x: rightX, y: topY)
        default:
            return CGPoint(x: leftX, y: bottomY)
        }
    }
    
    func exitPosition(for edge: MascotEdge, screenWidth: CGFloat, screenHeight: CGFloat) -> CGPoint {
        switch edge {
        case .left:
            return CGPoint(x: -60.0, y: currentY)
        case .right:
            return CGPoint(x: screenWidth + 60.0, y: currentY)
        default:
            return CGPoint(x: -60.0, y: currentY)
        }
    }
    
    func walkAlongCurrentEdge() {
        guard !isJumping && !isWalking else { return }
        
        let screenWidth = screenSize.width
        let screenHeight = screenSize.height
        
        let topY: CGFloat = 90
        let bottomY: CGFloat = screenHeight - 160
        
        let shouldSwitchEdge = Double.random(in: 0...1) < 0.25
        if shouldSwitchEdge {
            let nextEdge: MascotEdge = (currentEdge == .left) ? .right : .left
            let exitPt = exitPosition(for: currentEdge, screenWidth: screenWidth, screenHeight: screenHeight)
            
            isWalking = true
            withAnimation(.linear(duration: 0.16).repeatForever(autoreverses: true)) {
                walkCycle = 1.0
            }
            withAnimation(.easeIn(duration: 0.45)) {
                currentX = exitPt.x
                currentY = exitPt.y
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                let startX: CGFloat = (nextEdge == .left) ? -60.0 : (screenWidth + 60.0)
                let startY = CGFloat.random(in: topY...bottomY)
                
                self.currentEdge = nextEdge
                self.rotationAngle = self.rotationForEdge(nextEdge)
                self.currentX = startX
                self.currentY = startY
                
                let targetX: CGFloat = (nextEdge == .left) ? 35.0 : (screenWidth - 35.0)
                let targetY = CGFloat.random(in: topY...bottomY)
                
                let distance = abs(targetX - startX)
                let duration = distance / 40.0
                
                self.isFacingLeft = (nextEdge == .left) ? false : true
                self.isWalking = true
                withAnimation(.linear(duration: 0.16).repeatForever(autoreverses: true)) {
                    self.walkCycle = 1.0
                }
                
                withAnimation(.easeOut(duration: duration)) {
                    self.currentX = targetX
                    self.currentY = targetY
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                    self.isWalking = false
                    self.walkCycle = 0.0
                    self.scheduleNextWalk()
                }
            }
        } else {
            walkToRandomTargetOnEdge(currentEdge)
        }
    }
    
    func walkToRandomTargetOnEdge(_ edge: MascotEdge) {
        guard !isJumping && !isWalking else { return }
        
        let screenWidth = screenSize.width
        let screenHeight = screenSize.height
        
        let leftX: CGFloat = 35
        let rightX: CGFloat = screenWidth - 35
        let topY: CGFloat = 90
        let bottomY: CGFloat = screenHeight - 160
        
        var targetX = currentX
        var targetY = currentY
        
        switch edge {
        case .left:
            targetX = leftX
            targetY = CGFloat.random(in: topY...bottomY)
        case .right:
            targetX = rightX
            targetY = CGFloat.random(in: topY...bottomY)
        default:
            targetX = leftX
            targetY = CGFloat.random(in: topY...bottomY)
        }
        
        let distance = sqrt(pow(targetX - currentX, 2) + pow(targetY - currentY, 2))
        guard distance > 15 else {
            scheduleNextWalk()
            return
        }
        
        let speed: CGFloat = 28.0
        let duration = distance / speed
        
        isFacingLeft = targetY < currentY
        
        isWalking = true
        withAnimation(.linear(duration: 0.16).repeatForever(autoreverses: true)) {
            walkCycle = 1.0
        }
        
        withAnimation(.linear(duration: duration)) {
            currentX = targetX
            currentY = targetY
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            isWalking = false
            walkCycle = 0.0
            scheduleNextWalk()
        }
    }
    
    func scheduleNextWalk() {
        let idleTime = Double.random(in: 4.0...9.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + idleTime) {
            if !isJumping {
                walkAlongCurrentEdge()
            }
        }
    }
    
    func handleTabChange() {
        guard !isJumping else { return }
        
        if isMascotHiddenAfterTap {
            cooldownWorkItem?.cancel()
            cooldownWorkItem = nil
            isMascotHiddenAfterTap = false
        }
        
        let screenWidth = screenSize.width
        let screenHeight = screenSize.height
        
        let exitPt = exitPosition(for: currentEdge, screenWidth: screenWidth, screenHeight: screenHeight)
        
        isWalking = true
        withAnimation(.linear(duration: 0.16).repeatForever(autoreverses: true)) {
            walkCycle = 1.0
        }
        withAnimation(.easeIn(duration: 0.4)) {
            currentX = exitPt.x
            currentY = exitPt.y
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            let startEdge = [MascotEdge.left, MascotEdge.right].randomElement() ?? .left
            let startX: CGFloat
            let startY: CGFloat
            
            let leftX: CGFloat = 35
            let rightX: CGFloat = screenWidth - 35
            let topY: CGFloat = 90
            let bottomY: CGFloat = screenHeight - 160
            
            switch startEdge {
            case .left:
                startX = -60.0
                startY = CGFloat.random(in: topY...bottomY)
            case .right:
                startX = screenWidth + 60.0
                startY = CGFloat.random(in: topY...bottomY)
            default:
                startX = -60.0
                startY = CGFloat.random(in: topY...bottomY)
            }
            
            self.currentEdge = startEdge
            self.rotationAngle = self.rotationForEdge(startEdge)
            self.currentX = startX
            self.currentY = startY
            
            var targetX = startX
            var targetY = startY
            
            switch startEdge {
            case .left:
                targetX = leftX
                targetY = CGFloat.random(in: topY...bottomY)
            case .right:
                targetX = rightX
                targetY = CGFloat.random(in: topY...bottomY)
            default:
                targetX = leftX
                targetY = CGFloat.random(in: topY...bottomY)
            }
            
            let distance = sqrt(pow(targetX - startX, 2) + pow(targetY - startY, 2))
            let duration = distance / 40.0
            
            isFacingLeft = targetY < startY
            
            self.isWalking = true
            withAnimation(.linear(duration: 0.16).repeatForever(autoreverses: true)) {
                self.walkCycle = 1.0
            }
            
            withAnimation(.easeOut(duration: duration)) {
                self.currentX = targetX
                self.currentY = targetY
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                self.isWalking = false
                self.walkCycle = 0.0
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                    if !self.isJumping {
                        self.walkAlongCurrentEdge()
                    }
                }
            }
        }
    }
    
    func handleTap() {
        guard !isJumping else { return }
        isJumping = true
        isWalking = false
        walkCycle = 0.0
        
        tabAtTapTime = selectedTab
        
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
            scale = 1.45
            bodyScaleY = 0.75
            bodyScaleX = 1.15
            jumpOffset = 4
            shadowScale = 1.1
            shadowOpacity = 0.28
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
                bodyScaleY = 1.25
                bodyScaleX = 0.85
                jumpOffset = -35
                shadowScale = 0.5
                shadowOpacity = 0.06
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            withAnimation(.easeOut(duration: 0.15)) {
                bodyScaleY = 1.0
                bodyScaleX = 1.0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
                jumpOffset = 0
                bodyScaleY = 0.82
                bodyScaleX = 1.1
                shadowScale = 1.0
                shadowOpacity = 0.2
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                bodyScaleY = 1.0
                bodyScaleX = 1.0
                scale = 1.0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
            let screenWidth = screenSize.width
            let screenHeight = screenSize.height
            let exitPt = self.exitPosition(for: self.currentEdge, screenWidth: screenWidth, screenHeight: screenHeight)
            self.isWalking = true
            withAnimation(.linear(duration: 0.16).repeatForever(autoreverses: true)) {
                self.walkCycle = 1.0
            }
            withAnimation(.easeIn(duration: 0.45)) {
                self.currentX = exitPt.x
                self.currentY = exitPt.y
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            self.isJumping = false
            self.isWalking = false
            self.walkCycle = 0.0
            
            if self.selectedTab != self.tabAtTapTime {
                self.isMascotHiddenAfterTap = false
                self.handleTabChange()
            } else {
                self.isMascotHiddenAfterTap = true
                self.cooldownWorkItem?.cancel()
                
                let workItem = DispatchWorkItem {
                    guard self.isMascotHiddenAfterTap else { return }
                    self.isMascotHiddenAfterTap = false
                    self.handleTabChange()
                }
                self.cooldownWorkItem = workItem
                DispatchQueue.main.asyncAfter(deadline: .now() + 12.0, execute: workItem)
            }
        }
    }
}
