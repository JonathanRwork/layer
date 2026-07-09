import SwiftUI

struct MascotDrawingView: View {
    let outfit: MascotOutfit
    let resolvedCapColor: Color
    let isJumping: Bool
    let isWalking: Bool
    let walkCycle: CGFloat
    let isRainy: Bool
    let isCold: Bool
    let isHot: Bool
    let blink: Bool
    let wink: Bool
    let waveAngle: Double
    let bodyScaleX: CGFloat
    let bodyScaleY: CGFloat
    let shadowOpacity: Double
    let shadowScale: CGFloat
    let jumpOffset: CGFloat
    let offset: CGFloat
    
    init(
        outfit: MascotOutfit,
        resolvedCapColor: Color,
        isJumping: Bool,
        isWalking: Bool,
        walkCycle: CGFloat,
        isRainy: Bool,
        isCold: Bool,
        isHot: Bool,
        blink: Bool,
        wink: Bool,
        waveAngle: Double,
        bodyScaleX: CGFloat,
        bodyScaleY: CGFloat,
        shadowOpacity: Double,
        shadowScale: CGFloat,
        jumpOffset: CGFloat,
        offset: CGFloat
    ) {
        self.outfit = outfit
        self.resolvedCapColor = resolvedCapColor
        self.isJumping = isJumping
        self.isWalking = isWalking
        self.walkCycle = walkCycle
        self.isRainy = isRainy
        self.isCold = isCold
        self.isHot = isHot
        self.blink = blink
        self.wink = wink
        self.waveAngle = waveAngle
        self.bodyScaleX = bodyScaleX
        self.bodyScaleY = bodyScaleY
        self.shadowOpacity = shadowOpacity
        self.shadowScale = shadowScale
        self.jumpOffset = jumpOffset
        self.offset = offset
    }
    
    public var body: some View {
        ZStack {
            // 1. Soft Shadow (under the body, shrinks and fades when jumping)
            Ellipse()
                .fill(Color.black.opacity(shadowOpacity))
                .frame(width: 32 * bodyScaleX, height: 6)
                .scaleEffect(shadowScale)
                .offset(y: 44)
                .blur(radius: 1.5)
            
            // 2. Mascot Body and Clothes
            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    // Legs and Feet (Walk Animation)
                    HStack(spacing: 12) {
                        // Left Leg & Shoe
                        VStack(spacing: 0) {
                            Capsule()
                                .fill(Color.white)
                                .frame(width: 5, height: 12)
                            
                            // Shoe
                            RoundedRectangle(cornerRadius: 3)
                                .fill(outfit.shoesColor)
                                .frame(width: 10, height: 6)
                                .offset(x: -1)
                        }
                        .offset(y: isWalking ? walkCycle * 4 : 0)
                        
                        // Right Leg & Shoe
                        VStack(spacing: 0) {
                            Capsule()
                                .fill(Color.white)
                                .frame(width: 5, height: 12)
                            
                            // Shoe
                            RoundedRectangle(cornerRadius: 3)
                                .fill(outfit.shoesColor)
                                .frame(width: 10, height: 6)
                                .offset(x: 1)
                        }
                        .offset(y: isWalking ? -walkCycle * 4 : 0)
                    }
                    .offset(y: 66)
                    
                    // Body Base Shape
                    RoundedRectangle(cornerRadius: 22)
                        .fill(
                            LinearGradient(
                                colors: [Color.white, Color(red: 235/255, green: 243/255, blue: 255/255)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22)
                                .stroke(Color.white, lineWidth: 1.5)
                                .opacity(0.8)
                        )
                        .frame(width: 44, height: 68)
                        .shadow(color: Color.black.opacity(0.12), radius: 3, x: 0, y: 2)
                    
                    // Random Shirt Overlay (conforms to top)
                    RoundedRectangle(cornerRadius: 22)
                        .fill(outfit.shirtColor)
                        .frame(width: 44, height: 68)
                        .mask(
                            VStack {
                                Rectangle()
                                    .frame(height: 42)
                                Spacer()
                            }
                        )
                        .overlay(
                            ZStack {
                                if outfit.shirtStyle == "hoodie" {
                                    HStack(spacing: 8) {
                                        Capsule()
                                            .fill(Color.white.opacity(0.8))
                                            .frame(width: 1.5, height: 8)
                                        Capsule()
                                            .fill(Color.white.opacity(0.8))
                                            .frame(width: 1.5, height: 8)
                                    }
                                    .offset(y: 10)
                                } else if outfit.shirtStyle == "shirt" {
                                    Text("⭐")
                                        .font(.system(size: 8))
                                        .offset(y: 8)
                                } else {
                                    Rectangle()
                                        .fill(Color.white.opacity(0.3))
                                        .frame(height: 4)
                                        .offset(y: 12)
                                }
                            }
                            .frame(width: 44, height: 68, alignment: .top)
                        )
                    
                    // Random Pants Overlay (conforms to bottom)
                    RoundedRectangle(cornerRadius: 22)
                        .fill(outfit.pantsColor)
                        .frame(width: 44, height: 68)
                        .mask(
                            VStack {
                                Spacer()
                                Rectangle()
                                    .frame(height: 28)
                            }
                        )
                        .overlay(
                            ZStack {
                                if outfit.pantsStyle == "jeans" {
                                    HStack {
                                        Circle()
                                            .fill(Color.yellow.opacity(0.4))
                                            .frame(width: 2, height: 2)
                                        Spacer()
                                        Circle()
                                            .fill(Color.yellow.opacity(0.4))
                                            .frame(width: 2, height: 2)
                                    }
                                    .padding(.horizontal, 6)
                                    .offset(y: -4)
                                }
                            }
                            .frame(width: 44, height: 68, alignment: .bottom)
                        )
                    
                    // Weather-Adaptive Outfits Overlays (layered on top)
                    ZStack {
                        if isRainy {
                            // Raincoat Hood outline framing face
                            Circle()
                                .stroke(resolvedCapColor, lineWidth: 4.5)
                                .frame(width: 38, height: 38)
                                .offset(y: 3)
                        } else if isCold {
                            // Beanie and neck scarf
                            ZStack(alignment: .top) {
                                // Scarf neck ring
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(resolvedCapColor)
                                    .frame(width: 40, height: 8)
                                    .offset(y: 38)
                                    .overlay(
                                        HStack(spacing: 3) {
                                            Color.white.opacity(0.3).frame(width: 3)
                                            Color.clear.frame(width: 3)
                                            Color.white.opacity(0.3).frame(width: 3)
                                            Color.clear.frame(width: 3)
                                        }
                                        .mask(RoundedRectangle(cornerRadius: 4))
                                    )
                                
                                // Scarf hanging tail
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(resolvedCapColor)
                                    .frame(width: 7, height: 14)
                                    .offset(x: 8, y: 44)
                                    .rotationEffect(.degrees(isJumping ? 15 : 5), anchor: .top)
                                
                                // Beanie hat with pompom
                                ZStack(alignment: .top) {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 8, height: 8)
                                        .offset(y: -8)
                                    
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(resolvedCapColor)
                                        .frame(width: 36, height: 14)
                                        .offset(y: -2)
                                }
                            }
                        } else if isHot {
                            // Sideways cap
                            ZStack(alignment: .trailing) {
                                Capsule()
                                    .fill(resolvedCapColor)
                                    .frame(width: 28, height: 5)
                                    .offset(x: 10, y: 1)
                                
                                Circle()
                                    .fill(resolvedCapColor)
                                    .frame(width: 32, height: 18)
                                    .offset(y: -4)
                            }
                            .offset(x: -2, y: -10)
                        } else {
                            // Mild/Normal weather: Wear the cap style generated in the outfit
                            if outfit.baseCapStyle == "beanie" {
                                ZStack(alignment: .top) {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 8, height: 8)
                                        .offset(y: -8)
                                    
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(resolvedCapColor)
                                        .frame(width: 36, height: 14)
                                        .offset(y: -2)
                                }
                            } else if outfit.baseCapStyle == "sideways" {
                                ZStack(alignment: .trailing) {
                                    Capsule()
                                        .fill(resolvedCapColor)
                                        .frame(width: 28, height: 5)
                                        .offset(x: 10, y: 1)
                                    
                                    Circle()
                                        .fill(resolvedCapColor)
                                        .frame(width: 32, height: 18)
                                        .offset(y: -4)
                                }
                                .offset(x: -2, y: -10)
                            } else {
                                // Forward-facing cap
                                ZStack(alignment: .bottom) {
                                    Capsule()
                                        .fill(resolvedCapColor)
                                        .frame(width: 34, height: 6)
                                        .offset(y: 1)
                                    
                                    Circle()
                                        .fill(resolvedCapColor)
                                        .frame(width: 32, height: 18)
                                        .offset(y: -4)
                                }
                                .offset(y: -10)
                            }
                        }
                    }
                    .frame(width: 44, height: 68, alignment: .top)
                    
                    // Face Features (Eyes, Blush, Smile)
                    VStack(spacing: 2) {
                        // Eyes
                        HStack(spacing: 8) {
                            if isJumping {
                                Text("^")
                                    .font(.system(size: 11, weight: .black, design: .rounded))
                                    .foregroundColor(.black)
                                    .offset(y: 2)
                                Text("^")
                                    .font(.system(size: 11, weight: .black, design: .rounded))
                                    .foregroundColor(.black)
                                    .offset(y: 2)
                            } else if isHot || outfit.wearsSunglasses {
                                Text("🕶️")
                                    .font(.system(size: 11))
                                    .offset(y: 1)
                            } else {
                                // Left Eye
                                Circle()
                                    .fill(Color.black)
                                    .frame(width: 4, height: (blink || wink) ? 0.8 : 4)
                                    .overlay(
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 1.2, height: 1.2)
                                            .offset(x: -0.8, y: -0.8)
                                            .opacity((blink || wink) ? 0 : 1)
                                    )
                                
                                // Right Eye
                                Circle()
                                    .fill(Color.black)
                                    .frame(width: 4, height: blink ? 0.8 : 4)
                                    .overlay(
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 1.2, height: 1.2)
                                            .offset(x: -0.8, y: -0.8)
                                            .opacity(blink ? 0 : 1)
                                    )
                            }
                        }
                        .frame(height: 5)
                        .offset(y: 14)
                        
                        // Blush
                        HStack(spacing: 20) {
                            Circle()
                                .fill(Color.pink.opacity(0.5))
                                .frame(width: 6, height: 3)
                                .blur(radius: 0.6)
                            
                            Circle()
                                .fill(Color.pink.opacity(0.5))
                                .frame(width: 6, height: 3)
                                .blur(radius: 0.6)
                        }
                        .offset(y: 12)
                        
                        // Smile
                        if isJumping {
                            Circle()
                                .fill(Color.red.opacity(0.8))
                                .frame(width: 4, height: 4)
                                .offset(y: 11)
                        } else {
                            Path { path in
                                path.addArc(center: CGPoint(x: 2, y: 0), radius: 2, startAngle: .radians(0), endAngle: .radians(.pi), clockwise: false)
                            }
                            .stroke(Color.black, lineWidth: 1.0)
                            .frame(width: 4, height: 2)
                            .offset(y: 12)
                        }
                    }
                    .frame(width: 44)
                    
                    // Left Arm / Accessory (holds umbrella, cup, sunflower, or random toy)
                    ZStack {
                        if isRainy {
                            // Rain umbrella emoji
                            Text("☔")
                                .font(.system(size: 16))
                                .offset(x: -20, y: 22)
                            
                            Capsule()
                                .fill(Color.white)
                                .frame(width: 5, height: 12)
                                .rotationEffect(.degrees(-60))
                                .offset(x: -16, y: 30)
                        } else if isCold {
                            // Hot cocoa
                            Text("☕")
                                .font(.system(size: 12))
                                .offset(x: -18, y: 24)
                            
                            Capsule()
                                .fill(Color.white)
                                .frame(width: 5, height: 12)
                                .rotationEffect(.degrees(-45))
                                .offset(x: -15, y: 28)
                        } else if isHot {
                            // Sunflower
                            Text("🌻")
                                .font(.system(size: 13))
                                .offset(x: -20, y: 22)
                            
                            Capsule()
                                .fill(Color.white)
                                .frame(width: 5, height: 12)
                                .rotationEffect(.degrees(-45))
                                .offset(x: -15, y: 28)
                        } else {
                            // Random item
                            Text(outfit.randomAccessory)
                                .font(.system(size: 13))
                                .offset(x: -20, y: 22)
                            
                            Capsule()
                                .fill(Color.white)
                                .frame(width: 5, height: 12)
                                .rotationEffect(.degrees(-45))
                                .offset(x: -15, y: 28)
                        }
                    }
                    
                    // Right Arm (Waving arm)
                    Capsule()
                        .fill(Color.white)
                        .frame(width: 5, height: 16)
                        .rotationEffect(.degrees(waveAngle), anchor: .top)
                        .offset(x: 21, y: 26)
                }
            }
            .scaleEffect(x: bodyScaleX, y: bodyScaleY, anchor: .bottom)
            .offset(x: offset, y: jumpOffset)
        }
        .frame(width: 60, height: 90)
    }
}
