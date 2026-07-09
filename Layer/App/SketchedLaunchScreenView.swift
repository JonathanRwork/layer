import SwiftUI

struct SketchedLaunchScreenView: View {
    @Binding var isActive: Bool
    let isWeatherLoading: Bool
    let isAIClothingLoading: Bool
    
    @State private var startDrawing = false
    @State private var mascotOffset: CGFloat = 160
    @State private var mascotRotation: Double = 25
    @State private var logoScale: CGFloat = 0.2
    @State private var logoOpacity: Double = 0.0
    @State private var rotationAngle: Double = 0.0
    @State private var fadeOut = false
    @State private var isWaving = false
    
    // Status tracking for dismissal
    @State private var minimumTimeElapsed = false
    @State private var timeoutReached = false
    @State private var hasStartedExitAnimation = false
    
    // Staggered letters state
    @State private var letterOffsets: [CGFloat] = [25, 25, 25, 25, 25]
    @State private var letterOpacities: [Double] = [0.0, 0.0, 0.0, 0.0, 0.0]
    
    let letters = ["L", "A", "Y", "E", "R"]
    
    private var loadingStatusText: String {
        if isWeatherLoading {
            return "🌤️ Suche Sonnenstrahlen...".localized
        } else if isAIClothingLoading {
            return "🧥 KI-Stylist durchsucht Garderobe...".localized
        } else {
            return "Bereit!".localized
        }
    }
    
    var body: some View {
        ZStack {
            // Dark atmospheric background
            Color(hex: "0A0E17")
                .ignoresSafeArea()
            
            // Soft atmospheric radial light
            RadialGradient(colors: [Color.blue.opacity(0.18), .clear], center: .center, startRadius: 0, endRadius: 320)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // Sketched wobbly outline around logo
                ZStack {
                    if startDrawing {
                        // Drawing rotating wobbly orbit line
                        SketchyCircle(wobble: 1.5, frequency: 5)
                            .stroke(Color.cyan.opacity(0.8), lineWidth: 2.0)
                            .frame(width: 130, height: 130)
                            .rotationEffect(.degrees(rotationAngle))
                            .transition(.opacity.combined(with: .scale))
                    }
                    
                    // Large cloud/sun emoji in center
                    Text("🌤️")
                        .font(.system(size: 72))
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                        .shadow(color: .cyan.opacity(0.3), radius: logoOpacity > 0 ? 15 : 0)
                }
                .frame(width: 140, height: 140)
                
                // Sketched Drawing title "LAYER"
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        ForEach(0..<letters.count, id: \.self) { idx in
                            Text(letters[idx])
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .opacity(letterOpacities[idx])
                                .offset(y: letterOffsets[idx])
                                .shadow(color: .cyan.opacity(0.2), radius: 4)
                        }
                    }
                    
                    Text("Dein intelligenter Wetter-Stylist".localized)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                        .opacity(logoOpacity)
                        .offset(y: startDrawing ? 0 : 10)
                    
                    // Status Loader Info for the User
                    if isWeatherLoading || isAIClothingLoading {
                        Text(loadingStatusText)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.cyan)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 12)
                            .background(Color.cyan.opacity(0.08))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
                            )
                            .transition(.opacity.combined(with: .scale))
                            .offset(y: 8)
                    }
                }
                .offset(y: 10)
                
                Spacer()
                
                // Mascot peeks up from bottom, waves
                ZStack {
                    SecretMascotView(isStatic: true)
                        .scaleEffect(1.3)
                        .rotationEffect(.degrees(mascotRotation + (isWaving ? 6 : -6)))
                        .offset(y: mascotOffset + (isWaving ? -4 : 4))
                }
                .frame(height: 120)
            }
            .opacity(fadeOut ? 0 : 1)
        }
        .onAppear {
            // 1. Slow continuous rotation for the orbit
            withAnimation(.linear(duration: 10.0).repeatForever(autoreverses: false)) {
                rotationAngle = 360
            }
            
            // 2. Scale and fade in logo
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6, blendDuration: 0)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            // 3. Draw wobbly circle orbit
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    startDrawing = true
                }
            }
            
            // 4. Staggered letters entrance animation (Faster)
            for idx in 0..<letters.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15 + Double(idx) * 0.05) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                        letterOffsets[idx] = 0
                        letterOpacities[idx] = 1.0
                    }
                }
            }
            
            // 5. Mascot slides up, rotates, and bounces! (Earlier and crisper)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) {
                    mascotOffset = 0
                    mascotRotation = 0
                }
                
                // Start waving / breathing animation
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    isWaving = true
                }
            }
            
            // 6. Set minimum time elapsed and check for dismissal (Reduced from 3.0s to 1.0s)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                minimumTimeElapsed = true
                checkDismissal()
            }
            
            // 7. Safety timeout to prevent screen getting stuck (Reduced from 8.0s to 4.0s)
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                timeoutReached = true
                checkDismissal()
            }
        }
        .onChange(of: isWeatherLoading) {
            checkDismissal()
        }
        .onChange(of: isAIClothingLoading) {
            checkDismissal()
        }
    }
    
    private func checkDismissal() {
        let isLoading = isWeatherLoading || isAIClothingLoading
        
        guard minimumTimeElapsed else { return }
        guard !isLoading || timeoutReached else { return }
        guard !hasStartedExitAnimation else { return }
        
        hasStartedExitAnimation = true
        
        // Stop waving
        withAnimation(.easeInOut(duration: 0.3)) {
            isWaving = false
        }
        
        // Slide mascot back down
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            mascotOffset = 160
            mascotRotation = -20
        }
        
        // Fade out entire screen
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeInOut(duration: 0.5)) {
                fadeOut = true
            }
        }
        
        // Deactivate completely
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            isActive = false
        }
    }
}
