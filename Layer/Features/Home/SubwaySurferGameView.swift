import SwiftUI
import Combine

struct SubwaySurferGameView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: WeatherViewModel
    
    // Game constants
    private let laneCount = 3
    private let spawnInterval: Double = 0.95 // seconds (faster spawn!)
    private let baseSpeed: Double = 0.021 // faster base speed!
    
    // Game state
    @State private var isPlaying = false
    @State private var isGameOver = false
    @State private var score = 0
    @State private var coinsCollected = 0
    @State private var highScore = UserDefaults.standard.integer(forKey: "subway_surfer_highscore")
    
    @State private var playerLane = 1 // 0 = Left, 1 = Center, 2 = Right
    @State private var playerJumpY: CGFloat = 0
    @State private var playerScaleY: CGFloat = 1.0
    @State private var playerRotation: Double = 0
    
    @State private var isJumping = false
    @State private var isDucking = false
    
    @State private var obstacles: [GameObstacle] = []
    @State private var coins: [GameCoin] = []
    
    @State private var lastSpawnTime = Date()
    @State private var speedMultiplier: Double = 1.0
    @State private var scoreTimer: Date = Date()
    
    // Sketched background variables
    @State private var gridLinesOffset: CGFloat = 0
    
    // Audio / Haptic feedback helper
    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        ZStack {
            // Dynamic Animated Weather Background
            DynamicHomeWeatherBackground(viewModel: viewModel, timeTravelStore: viewModel.timeTravelStore)
                .ignoresSafeArea()
            
            // Dark Overlay to keep game elements highly readable
            Color.black.opacity(0.72)
                .ignoresSafeArea()
            
            // Hand-drawn background Grid lines moving down
            GeometryReader { geo in
                // Vanishing point background
                Canvas { context, size in
                    let cx = size.width / 2
                    let cy = size.height * 0.15
                    
                    // Draw lane dividers
                    var path = Path()
                    // Left lane outer
                    path.addPath(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: -50, y: size.height), wobble: 2))
                    // Left-Center divider
                    path.addPath(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: size.width * 0.28, y: size.height), wobble: 2.5))
                    // Center-Right divider
                    path.addPath(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: size.width * 0.72, y: size.height), wobble: 2.5))
                    // Right lane outer
                    path.addPath(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: size.width + 50, y: size.height), wobble: 2))
                    
                    context.stroke(path, with: .color(.white.opacity(0.15)), lineWidth: 2)
                    
                    // Draw moving horizontal sketchy grid bars to simulate forward speed
                    var gridPath = Path()
                    let totalLines = 8
                    for i in 0..<totalLines {
                        let progress = CGFloat(i) / CGFloat(totalLines)
                        // Add animation offset to simulate movement
                        let animatedProgress = (progress + (gridLinesOffset / 100.0)).truncatingRemainder(dividingBy: 1.0)
                        
                        // Map y from top vanishing point to bottom using a quadratic curve for depth
                        let lineY = cy + (size.height - cy) * pow(animatedProgress, 1.8)
                        let leftBound = -100 + (cx + 100) * (1.0 - animatedProgress)
                        let rightBound = size.width + 100 - (size.width + 100 - cx) * (1.0 - animatedProgress)
                        
                        gridPath.addPath(sketchyLine(from: CGPoint(x: leftBound, y: lineY), to: CGPoint(x: rightBound, y: lineY), wobble: 1.2))
                    }
                    context.stroke(gridPath, with: .color(.cyan.opacity(0.12)), lineWidth: 1.5)
                }
                .ignoresSafeArea()
            }
            
            // Core Game View
            VStack {
                // Header (Back Button Space, Centered Score & Coins)
                HStack {
                    // Left spacer to clear the discrete back button (positioned at top left)
                    Spacer()
                        .frame(width: 50)
                    
                    Spacer()
                    
                    // Centered Score & Highscore above it
                    VStack(spacing: 1) {
                        HStack(spacing: 4) {
                            Text("BEST:")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.4))
                            Text("\(highScore)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.pink.opacity(0.8))
                        }
                        
                        Text("\(score)")
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                            .foregroundColor(.cyan)
                    }
                    
                    Spacer()
                    
                    // Right: Weather Coins Counter
                    HStack(spacing: 4) {
                        Text("☀️")
                            .font(.system(size: 16))
                        Text("\(coinsCollected)")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundColor(.yellow)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white.opacity(0.06))
                            SketchyRectangle(wobble: 1.0, overshoot: 2)
                                .stroke(Color.yellow.opacity(0.4), lineWidth: 1.0)
                        }
                    )
                    .frame(width: 80, alignment: .trailing)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                
                Spacer()
                
                // Lane play area
                GeometryReader { geo in
                    ZStack {
                        // Game elements (Coins)
                        ForEach(coins) { coin in
                            let coords = calculateCoords(lane: coin.lane, yProgress: coin.yProgress, size: geo.size)
                            let scale = 0.3 + (coin.yProgress * 1.0)
                            
                            Text("☀️")
                                .font(.system(size: 24))
                                .scaleEffect(scale)
                                .shadow(color: .orange.opacity(0.4), radius: 5)
                                .position(coords)
                        }
                        
                        // Game elements (Obstacles)
                        ForEach(obstacles) { obstacle in
                            let coords = calculateCoords(lane: obstacle.lane, yProgress: obstacle.yProgress, size: geo.size)
                            let scale = 0.3 + (obstacle.yProgress * 1.0)
                            
                            VStack(spacing: 2) {
                                Text(obstacle.type.icon)
                                    .font(.system(size: 32))
                                
                                Text(obstacle.type.label)
                                    .font(.system(size: 8, weight: .black, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 4)
                                    .background(obstacle.type.color.opacity(0.8))
                                    .cornerRadius(4)
                            }
                            .scaleEffect(scale)
                            .shadow(color: obstacle.type.color.opacity(0.3), radius: 6)
                            .position(coords)
                        }
                        
                        // Mascot Player
                        let playerCoords = calculateCoords(lane: playerLane, yProgress: 0.86, size: geo.size)
                        
                        SecretMascotView(isStatic: true)
                            .scaleEffect(1.3)
                            .offset(y: playerJumpY)
                            .scaleEffect(y: playerScaleY, anchor: .bottom)
                            .rotationEffect(.degrees(playerRotation))
                            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: playerLane)
                            .position(playerCoords)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 15)
                            .onEnded { value in
                                guard isPlaying && !isGameOver else { return }
                                
                                let horizontal = value.translation.width
                                let vertical = value.translation.height
                                
                                if abs(horizontal) > abs(vertical) {
                                    if horizontal < -30 {
                                        movePlayerLane(by: -1) // swipe left
                                    } else if horizontal > 30 {
                                        movePlayerLane(by: 1) // swipe right
                                    }
                                } else {
                                    if vertical < -30 {
                                        jump() // swipe up
                                    } else if vertical > 30 {
                                        duck() // swipe down
                                    }
                                }
                            }
                    )
                }
                
                Spacer()
                
                // Sketched arrow & action buttons at the bottom for easy simulator control
                HStack(spacing: 24) {
                    Button {
                        movePlayerLane(by: -1)
                    } label: {
                        arrowButton(icon: "arrow.left")
                    }
                    
                    VStack(spacing: 8) {
                        Button {
                            jump()
                        } label: {
                            actionButton(label: "JUMP ⬆️", accentColor: .orange)
                        }
                        
                        Button {
                            duck()
                        } label: {
                            actionButton(label: "DUCK ⬇️", accentColor: .cyan)
                        }
                    }
                    
                    Button {
                        movePlayerLane(by: 1)
                    } label: {
                        arrowButton(icon: "arrow.right")
                    }
                }
                .padding(.bottom, 24)
            }
            .blur(radius: (!isPlaying || isGameOver) ? 6 : 0)
            
            // HUD / Overlay States (Start & Game Over Screens)
            if !isPlaying {
                startScreen
            } else if isGameOver {
                gameOverScreen
            }
            
            // Discrete dismiss button for Easter Egg access
            VStack {
                HStack {
                    Button {
                        triggerHaptic(.light)
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white.opacity(0.4))
                            .padding(10)
                            .background(
                                SketchyCircle(wobble: 1.0, frequency: 3)
                                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 20)
                    .padding(.top, 10)
                    
                    Spacer()
                }
                Spacer()
            }
        }
        .onReceive(Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()) { _ in
            gameLoopTick()
        }
        .onAppear {
            viewModel.isGameActive = true
        }
        .onDisappear {
            viewModel.isGameActive = false
        }
    }
    
    // MARK: - Game Loop Engine
    
    private func gameLoopTick() {
        guard isPlaying && !isGameOver else { return }
        
        let deltaSpeed = baseSpeed * speedMultiplier
        
        // 1. Move Grid lines to animate speed
        gridLinesOffset = (gridLinesOffset + CGFloat(deltaSpeed * 100)).truncatingRemainder(dividingBy: 100.0)
        
        // 2. Spawn logic
        let now = Date()
        if now.timeIntervalSince(lastSpawnTime) > (spawnInterval / speedMultiplier) {
            spawnElements()
            lastSpawnTime = now
        }
        
        // 3. Move & filter obstacles
        var activeObstacles: [GameObstacle] = []
        for var obs in obstacles {
            obs.yProgress += deltaSpeed
            if obs.yProgress < 1.1 {
                // Check Collision
                if obs.lane == playerLane && obs.yProgress >= 0.78 && obs.yProgress <= 0.88 {
                    // Check if player bypassed it
                    var crashed = false
                    if obs.type == .barrier {
                        crashed = !isJumping
                    } else if obs.type == .cloud {
                        crashed = !isDucking
                    } else {
                        // Train or regular block -> crash always
                        crashed = true
                    }
                    
                    if crashed {
                        triggerGameOver()
                        return
                    }
                }
                activeObstacles.append(obs)
            }
        }
        self.obstacles = activeObstacles
        
        // 4. Move & filter coins
        var activeCoins: [GameCoin] = []
        for var coin in coins {
            coin.yProgress += deltaSpeed
            if coin.yProgress < 1.1 {
                // Check collection
                if coin.lane == playerLane && coin.yProgress >= 0.78 && coin.yProgress <= 0.88 {
                    // Collect!
                    score += 15
                    coinsCollected += 1
                    triggerHaptic(.light)
                } else {
                    activeCoins.append(coin)
                }
            }
        }
        self.coins = activeCoins
        
        // 5. Increase score over time
        if now.timeIntervalSince(scoreTimer) > 0.2 {
            score += 1
            scoreTimer = now
        }
        
        // 6. Increase difficulty speed slowly
        if speedMultiplier < 2.5 {
            speedMultiplier += 0.0008
        }
    }
    
    private func spawnElements() {
        let rand = Double.random(in: 0...1)
        
        if rand < 0.75 { // 75% chance of obstacle spawn
            // Decide if we should do a double spawn (40% chance of blocking two lanes at once)
            let isDoubleSpawn = Double.random(in: 0...1) < 0.40
            
            if isDoubleSpawn {
                // Select two different lanes to block, leaving one free
                let freeLane = Int.random(in: 0..<laneCount)
                let blockedLanes = (0..<laneCount).filter { $0 != freeLane }
                
                let types: [ObstacleType] = [.barrier, .train, .cloud]
                
                for lane in blockedLanes {
                    let selectedType = types.randomElement() ?? .barrier
                    let newObs = GameObstacle(lane: lane, yProgress: 0.0, type: selectedType)
                    obstacles.append(newObs)
                }
            } else {
                // Single spawn
                let spawnLane = Int.random(in: 0..<laneCount)
                let types: [ObstacleType] = [.barrier, .train, .cloud]
                let selectedType = types.randomElement() ?? .barrier
                let newObs = GameObstacle(lane: spawnLane, yProgress: 0.0, type: selectedType)
                obstacles.append(newObs)
            }
        } else {
            // Spawn coins
            let spawnLane = Int.random(in: 0..<laneCount)
            let coin1 = GameCoin(lane: spawnLane, yProgress: 0.0)
            let coin2 = GameCoin(lane: spawnLane, yProgress: -0.15)
            coins.append(contentsOf: [coin1, coin2])
        }
    }
    
    private func triggerGameOver() {
        isGameOver = true
        isPlaying = false
        triggerHaptic(.heavy)
        
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "subway_surfer_highscore")
        }
    }
    
    // MARK: - Navigation Coordinates Projection
    
    private func calculateCoords(lane: Int, yProgress: Double, size: CGSize) -> CGPoint {
        let cx = size.width / 2
        let cy = size.height * 0.15 // vanishing point
        
        
        // Interpolate horizontal position based on perspective lines
        let t = CGFloat(yProgress)
        // Center x of active lane at the bottom
        let bottomLaneX: CGFloat
        switch lane {
        case 0: // Left
            bottomLaneX = size.width * 0.15
        case 1: // Center
            bottomLaneX = size.width * 0.5
        default: // Right
            bottomLaneX = size.width * 0.85
        }
        
        // Linear interpolation from vanishing point to bottom lane center
        let lineX = cx + (bottomLaneX - cx) * t
        let lineY = cy + (size.height - cy) * pow(t, 1.8) // quadratic depth for better speed feel
        
        return CGPoint(x: lineX, y: lineY)
    }
    
    // MARK: - Player Actions
    
    private func movePlayerLane(by offset: Int) {
        guard isPlaying && !isGameOver else { return }
        let targetLane = playerLane + offset
        if targetLane >= 0 && targetLane < laneCount {
            playerLane = targetLane
            triggerHaptic(.light)
            
            // Quick roll rotation effect for movement feel
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
                playerRotation = offset > 0 ? 12 : -12
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring()) {
                    playerRotation = 0
                }
            }
        }
    }
    
    private func jump() {
        guard isPlaying && !isGameOver && !isJumping && !isDucking else { return }
        isJumping = true
        triggerHaptic(.medium)
        
        // Jump curve
        withAnimation(.easeOut(duration: 0.3)) {
            playerJumpY = -90
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeIn(duration: 0.3)) {
                playerJumpY = 0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            isJumping = false
        }
    }
    
    private func duck() {
        guard isPlaying && !isGameOver && !isJumping && !isDucking else { return }
        isDucking = true
        triggerHaptic(.medium)
        
        // Duck squashing animation
        withAnimation(.spring(response: 0.15, dampingFraction: 0.6)) {
            playerScaleY = 0.55
            playerJumpY = 15
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                playerScaleY = 1.0
                playerJumpY = 0
            }
            isDucking = false
        }
    }
    
    private func startNewGame() {
        score = 0
        coinsCollected = 0
        obstacles.removeAll()
        coins.removeAll()
        playerLane = 1
        speedMultiplier = 1.0
        playerJumpY = 0
        playerScaleY = 1.0
        playerRotation = 0
        isJumping = false
        isDucking = false
        isGameOver = false
        isPlaying = true
        lastSpawnTime = Date()
        scoreTimer = Date()
        triggerHaptic(.medium)
    }
    
    // MARK: - Subviews
    
    private func arrowButton(icon: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
                .frame(width: 65, height: 65)
            SketchyRectangle(wobble: 1.0, overshoot: 4)
                .stroke(Color.white.opacity(0.4), lineWidth: 1.5)
                .frame(width: 65, height: 65)
            
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.white)
        }
    }
    
    private func actionButton(label: String, accentColor: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
                .frame(width: 140, height: 44)
            SketchyRectangle(wobble: 1.0, overshoot: 4)
                .stroke(accentColor.opacity(0.4), lineWidth: 1.5)
                .frame(width: 140, height: 44)
            
            Text(label)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
        }
    }
    
    private var startScreen: some View {
        VStack(spacing: 24) {
            Spacer()
            
            VStack(spacing: 6) {
                Text("SUBWAY METEO RUN")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Weiche den Wetterhürden aus!")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            // Mascot preview
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    .frame(width: 130, height: 130)
                
                SecretMascotView(isStatic: true)
                    .scaleEffect(1.6)
            }
            .padding(.vertical, 10)
            
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("⬅️ ➡️")
                    Text("Wische oder nutze die Pfeile zum Spurwechsel")
                        .font(.system(size: 12))
                }
                HStack(spacing: 8) {
                    Text("🚧 Hurde:")
                    Text("Springe drüber mit JUMP (Spurwechsel geht auch)")
                        .font(.system(size: 12))
                }
                HStack(spacing: 8) {
                    Text("⛈️ Gewitterwolke:")
                    Text("Duck dich drunter mit DUCK (nicht springen!)")
                        .font(.system(size: 12))
                }
                HStack(spacing: 8) {
                    Text("🚂 Zug:")
                    Text("Weiche aus! Kann nicht übersprungen werden")
                        .font(.system(size: 12))
                }
            }
            .padding(16)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.04))
                    SketchyRectangle(wobble: 1.0, overshoot: 4)
                        .stroke(Color.cyan.opacity(0.2), lineWidth: 1.2)
                }
            )
            .foregroundColor(.white.opacity(0.8))
            .padding(.horizontal, 30)
            
            Button {
                startNewGame()
            } label: {
                Text("SPIEL STARTEN")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 16)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(Color.cyan)
                            SketchyRectangle(wobble: 1.2, overshoot: 5)
                                .stroke(Color.white, lineWidth: 2)
                        }
                    )
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.85))
    }
    
    private var gameOverScreen: some View {
        VStack(spacing: 24) {
            Spacer()
            
            VStack(spacing: 8) {
                Text("💥 CRASH! 💥")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundColor(.red)
                
                Text("Das Maskottchen wurde getroffen!")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
            
            VStack(spacing: 12) {
                HStack {
                    Text("Dein Score:")
                    Spacer()
                    Text("\(score)")
                        .fontWeight(.bold)
                }
                HStack {
                    Text("Gesammelte Sonnen:")
                    Spacer()
                    Text("☀️ \(coinsCollected)")
                        .foregroundColor(.yellow)
                        .fontWeight(.bold)
                }
                Divider()
                    .background(Color.white.opacity(0.2))
                HStack {
                    Text("Highscore:")
                    Spacer()
                    Text("\(highScore)")
                        .foregroundColor(.pink)
                        .fontWeight(.bold)
                }
            }
            .font(.system(size: 16, design: .monospaced))
            .foregroundColor(.white)
            .padding(20)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.04))
                    SketchyRectangle(wobble: 1.0, overshoot: 4)
                        .stroke(Color.red.opacity(0.4), lineWidth: 1.5)
                }
            )
            .padding(.horizontal, 40)
            
            Button {
                startNewGame()
            } label: {
                Text("ERNEUT VERSUCHEN 🔄")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 16)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(Color.pink)
                            SketchyRectangle(wobble: 1.2, overshoot: 5)
                                .stroke(Color.white, lineWidth: 2)
                        }
                    )
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.92))
    }
}

// MARK: - Game Elements Data Models

enum ObstacleType {
    case barrier
    case train
    case cloud
    
    var icon: String {
        switch self {
        case .barrier: return "🚧"
        case .train: return "🚇"
        case .cloud: return "⛈️"
        }
    }
    
    var label: String {
        switch self {
        case .barrier: return "JUMP"
        case .train: return "AVOID"
        case .cloud: return "DUCK"
        }
    }
    
    var color: Color {
        switch self {
        case .barrier: return .orange
        case .train: return .red
        case .cloud: return .cyan
        }
    }
}

struct GameObstacle: Identifiable {
    let id = UUID()
    let lane: Int
    var yProgress: Double
    let type: ObstacleType
}

struct GameCoin: Identifiable {
    let id = UUID()
    let lane: Int
    var yProgress: Double
}
