import SwiftUI
import UIKit

// MARK: - Premium Haptics
struct HapticHelper {
    static func triggerSuccess() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }
    
    static func triggerWarning() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
    }
    
    static func triggerError() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }
    
    static func triggerSelection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }
    
    static func triggerLight() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
    
    static func triggerMedium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }
    
    static func triggerHeavy() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        generator.impactOccurred()
    }
}

// MARK: - Press States & Spring Physics
struct PremiumScaleButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    HapticHelper.triggerLight()
                }
            }
    }
}

extension ButtonStyle where Self == PremiumScaleButtonStyle {
    static var premiumScale: PremiumScaleButtonStyle {
        PremiumScaleButtonStyle()
    }
}

// MARK: - Tap Modifier for Views
struct PremiumTapModifier: ViewModifier {
    var scale: CGFloat = 0.96
    var action: () -> Void
    
    @State private var isPressed = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? scale : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isPressed)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        // Simple cancel: if drag goes too far, release press
                        let boundary: CGFloat = 40
                        let isInside = abs(value.translation.width) < boundary && abs(value.translation.height) < boundary
                        if isInside && !isPressed {
                            isPressed = true
                            HapticHelper.triggerLight()
                        } else if !isInside && isPressed {
                            isPressed = false
                        }
                    }
                    .onEnded { value in
                        if isPressed {
                            isPressed = false
                            action()
                        }
                    }
            )
    }
}

extension View {
    func onPremiumTap(scale: CGFloat = 0.96, perform action: @escaping () -> Void) -> some View {
        self.modifier(PremiumTapModifier(scale: scale, action: action))
    }
}

// MARK: - Text Field Focus Glow Modifier
struct PremiumGlowTextFieldModifier: ViewModifier {
    var isFocused: Bool
    var color: Color = .blue
    
    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    if isFocused {
                        // Soft outer breathing gradient glow
                        RoundedRectangle(cornerRadius: 15)
                            .fill(
                                RadialGradient(
                                    gradient: Gradient(colors: [color.opacity(0.18), .clear]),
                                    center: .center,
                                    startRadius: 5,
                                    endRadius: 55
                                )
                            )
                            .blur(radius: 6)
                            .transition(.opacity.animation(.easeInOut(duration: 0.25)))
                    }
                }
            )
            .overlay(
                ZStack {
                    if isFocused {
                        // Sharp glowing border overlay
                        SketchyRectangle(wobble: 1.0, overshoot: 4)
                            .stroke(color.opacity(0.6), lineWidth: 1.2)
                            .transition(.opacity.animation(.easeInOut(duration: 0.2)))
                    }
                }
            )
    }
}

extension View {
    func premiumFocusGlow(isFocused: Bool, color: Color = .blue) -> some View {
        self.modifier(PremiumGlowTextFieldModifier(isFocused: isFocused, color: color))
    }
}

// MARK: - Shimmer Loading Modifier
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    let w = geo.size.width
                    
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.18), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: w * 2)
                    .offset(x: -w + (phase * w * 2))
                    .blendMode(.screen)
                }
                .mask(content)
            )
            .onAppear {
                withAnimation(
                    .linear(duration: 1.8)
                    .repeatForever(autoreverses: false)
                ) {
                    phase = 1.0
                }
            }
    }
}

extension View {
    func shimmering() -> some View {
        self.modifier(ShimmerModifier())
    }
}
