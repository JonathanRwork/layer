import SwiftUI

struct BodySensitivitySettingsView: View {
    @Environment(\.dismiss) var dismiss
    
    @AppStorage("bodyTemp_headNeckShoulders") private var headSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_armsUnderarms") private var armsSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_chestBackBelly") private var torsoSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_buttIntimate") private var pelvisSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_thighCalf") private var legsSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_footSoleHeel") private var feetSensitivity: TemperatureSensitivity = .neutral
    
    @State private var selectedArea: BodyArea? = .head
    
    enum BodyArea: String, CaseIterable {
        case head = "Kopf, Hals, Schultern"
        case arms = "Arme, Achseln"
        case torso = "Brust, Rücken, Bauch"
        case pelvis = "Arsch, Intimbereich"
        case legs = "Oberschenkel, Wade"
        case feet = "Fuß, Sohle, Ferse"
        
        var displayName: String {
            rawValue.localized
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Header description
                Text("Stelle hier dein persönliches Temperaturempfinden ein. Die Outfitempfehlungen passen sich automatisch an.".localized)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                HStack(spacing: 12) {
                    // Body sketch drawing
                    bodySketchContainer
                        .frame(width: 140, height: 250)
                        .padding(.leading, 8)
                    
                    // Control panel for active area
                    VStack(alignment: .leading, spacing: 10) {
                        if let area = selectedArea {
                            Text(area.displayName)
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                            
                            let binding = sensitivityBinding(for: area)
                            
                            VStack(spacing: 8) {
                                ForEach(TemperatureSensitivity.allCases, id: \.self) { val in
                                    Button {
                                        binding.wrappedValue = val
                                        hapticFeedback(.medium)
                                    } label: {
                                        HStack {
                                            Text(val.emoji)
                                            Text(val.displayName)
                                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            Spacer()
                                            if binding.wrappedValue == val {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundColor(val.color)
                                                    .font(.system(size: 14))
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(binding.wrappedValue == val ? val.color.opacity(0.12) : Color.white.opacity(0.04))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .stroke(binding.wrappedValue == val ? val.color.opacity(0.4) : Color.clear, lineWidth: 1)
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            Text(description(for: area))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(.white.opacity(0.5))
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 4)
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "hand.tap")
                                    .font(.system(size: 24))
                                    .foregroundColor(.white.opacity(0.3))
                                Text("Tippe auf eine Körperzone...".localized)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.5))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .padding(.trailing, 8)
                }
                .padding()
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(white: 0.05).opacity(0.8))
                        
                        SketchyRectangle(wobble: 1.2, overshoot: 4)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1.5)
                    }
                )
                .padding(.horizontal)
                
                // List of all zones for quick overview and accessibility
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(BodyArea.allCases, id: \.self) { area in
                            let sensitivity = sensitivityFor(area)
                            Button {
                                selectedArea = area
                                hapticFeedback(.light)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(area.displayName)
                                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                                            .foregroundColor(.white)
                                        Text(description(for: area))
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundColor(.white.opacity(0.5))
                                    }
                                    
                                    Spacer()
                                    
                                    HStack(spacing: 6) {
                                        Text(sensitivity.emoji)
                                        Text(sensitivity.displayName)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(sensitivity.color)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(sensitivity.color.opacity(0.1))
                                    .cornerRadius(8)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(selectedArea == area ? Color.white.opacity(0.08) : Color.white.opacity(0.02))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14)
                                                .stroke(selectedArea == area ? Color.white.opacity(0.3) : Color.clear, lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("Zonen & Empfinden".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fertig".localized) {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                }
            }
            .background(
                LinearGradient(colors: [Color(hex: "0A2E20"), Color(hex: "134E5E"), Color(hex: "5A9E70")], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .preferredColorScheme(.dark)
        }
    }
    
    private var bodySketchContainer: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let cx = w / 2
            
            ZStack {
                // 1. Kopf, Hals, Schultern (Head, Neck, Shoulders)
                ZStack {
                    // Head
                    Circle()
                        .fill(headSensitivity.color.opacity(selectedArea == .head ? 0.35 : 0.15))
                        .frame(width: 32, height: 32)
                        .position(x: cx, y: 30)
                    SketchyCircle(wobble: 1.5, frequency: 5)
                        .stroke(selectedArea == .head ? .white : headSensitivity.color.opacity(0.8), lineWidth: selectedArea == .head ? 2.5 : 1.5)
                        .frame(width: 32, height: 32)
                        .position(x: cx, y: 30)
                    
                    // Neck
                    Rectangle()
                        .fill(headSensitivity.color.opacity(selectedArea == .head ? 0.35 : 0.15))
                        .frame(width: 10, height: 12)
                        .position(x: cx, y: 50)
                    SketchyRectangle(wobble: 1.0, overshoot: 1)
                        .stroke(selectedArea == .head ? .white : headSensitivity.color.opacity(0.8), lineWidth: selectedArea == .head ? 2.0 : 1.2)
                        .frame(width: 10, height: 12)
                        .position(x: cx, y: 50)
                    
                    // Shoulders
                    Rectangle()
                        .fill(headSensitivity.color.opacity(selectedArea == .head ? 0.35 : 0.15))
                        .frame(width: 66, height: 10)
                        .position(x: cx, y: 60)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedArea == .head ? .white : headSensitivity.color.opacity(0.8), lineWidth: selectedArea == .head ? 2.0 : 1.2)
                        .frame(width: 66, height: 10)
                        .position(x: cx, y: 60)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hapticFeedback(.light)
                    selectedArea = .head
                }
                
                // 2. Torso (Brust, Rücken, Bauch)
                ZStack {
                    Rectangle()
                        .fill(torsoSensitivity.color.opacity(selectedArea == .torso ? 0.35 : 0.15))
                        .frame(width: 46, height: 60)
                        .position(x: cx, y: 95)
                    SketchyRectangle(wobble: 1.3, overshoot: 2)
                        .stroke(selectedArea == .torso ? .white : torsoSensitivity.color.opacity(0.8), lineWidth: selectedArea == .torso ? 2.5 : 1.5)
                        .frame(width: 46, height: 60)
                        .position(x: cx, y: 95)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hapticFeedback(.light)
                    selectedArea = .torso
                }
                
                // 3. Arme, Achseln
                ZStack {
                    // Left Arm
                    Rectangle()
                        .fill(armsSensitivity.color.opacity(selectedArea == .arms ? 0.35 : 0.15))
                        .frame(width: 12, height: 65)
                        .position(x: cx - 35, y: 102)
                    SketchyRectangle(wobble: 1.1, overshoot: 2)
                        .stroke(selectedArea == .arms ? .white : armsSensitivity.color.opacity(0.8), lineWidth: selectedArea == .arms ? 2.0 : 1.2)
                        .frame(width: 12, height: 65)
                        .position(x: cx - 35, y: 102)
                    
                    // Right Arm
                    Rectangle()
                        .fill(armsSensitivity.color.opacity(selectedArea == .arms ? 0.35 : 0.15))
                        .frame(width: 12, height: 65)
                        .position(x: cx + 35, y: 102)
                    SketchyRectangle(wobble: 1.1, overshoot: 2)
                        .stroke(selectedArea == .arms ? .white : armsSensitivity.color.opacity(0.8), lineWidth: selectedArea == .arms ? 2.0 : 1.2)
                        .frame(width: 12, height: 65)
                        .position(x: cx + 35, y: 102)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hapticFeedback(.light)
                    selectedArea = .arms
                }
                
                // 4. Hintern, Intimbereich (Pelvis)
                ZStack {
                    Rectangle()
                        .fill(pelvisSensitivity.color.opacity(selectedArea == .pelvis ? 0.35 : 0.15))
                        .frame(width: 46, height: 20)
                        .position(x: cx, y: 135)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedArea == .pelvis ? .white : pelvisSensitivity.color.opacity(0.8), lineWidth: selectedArea == .pelvis ? 2.5 : 1.5)
                        .frame(width: 46, height: 20)
                        .position(x: cx, y: 135)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hapticFeedback(.light)
                    selectedArea = .pelvis
                }
                
                // 5. Oberschenkel, Wade (Legs)
                ZStack {
                    // Left Leg
                    Rectangle()
                        .fill(legsSensitivity.color.opacity(selectedArea == .legs ? 0.35 : 0.15))
                        .frame(width: 15, height: 75)
                        .position(x: cx - 14, y: 182)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedArea == .legs ? .white : legsSensitivity.color.opacity(0.8), lineWidth: selectedArea == .legs ? 2.0 : 1.2)
                        .frame(width: 15, height: 75)
                        .position(x: cx - 14, y: 182)
                    
                    // Right Leg
                    Rectangle()
                        .fill(legsSensitivity.color.opacity(selectedArea == .legs ? 0.35 : 0.15))
                        .frame(width: 15, height: 75)
                        .position(x: cx + 14, y: 182)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedArea == .legs ? .white : legsSensitivity.color.opacity(0.8), lineWidth: selectedArea == .legs ? 2.0 : 1.2)
                        .frame(width: 15, height: 75)
                        .position(x: cx + 14, y: 182)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hapticFeedback(.light)
                    selectedArea = .legs
                }
                
                // 6. Fuß, Sohle, Ferse (Feet)
                ZStack {
                    // Left Foot
                    Rectangle()
                        .fill(feetSensitivity.color.opacity(selectedArea == .feet ? 0.35 : 0.15))
                        .frame(width: 18, height: 10)
                        .position(x: cx - 17, y: 226)
                    SketchyRectangle(wobble: 1.0, overshoot: 1)
                        .stroke(selectedArea == .feet ? .white : feetSensitivity.color.opacity(0.8), lineWidth: selectedArea == .feet ? 2.0 : 1.2)
                        .frame(width: 18, height: 10)
                        .position(x: cx - 17, y: 226)
                    
                    // Right Foot
                    Rectangle()
                        .fill(feetSensitivity.color.opacity(selectedArea == .feet ? 0.35 : 0.15))
                        .frame(width: 18, height: 10)
                        .position(x: cx + 17, y: 226)
                    SketchyRectangle(wobble: 1.0, overshoot: 1)
                        .stroke(selectedArea == .feet ? .white : feetSensitivity.color.opacity(0.8), lineWidth: selectedArea == .feet ? 2.0 : 1.2)
                        .frame(width: 18, height: 10)
                        .position(x: cx + 17, y: 226)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hapticFeedback(.light)
                    selectedArea = .feet
                }
            }
        }
        .background(
            ZStack {
                // Sketched grid box for the model
                SketchyRectangle(wobble: 1.0, overshoot: 4)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            }
        )
    }
    
    private func sensitivityBinding(for area: BodyArea) -> Binding<TemperatureSensitivity> {
        switch area {
        case .head: return $headSensitivity
        case .arms: return $armsSensitivity
        case .torso: return $torsoSensitivity
        case .pelvis: return $pelvisSensitivity
        case .legs: return $legsSensitivity
        case .feet: return $feetSensitivity
        }
    }
    
    private func sensitivityFor(_ area: BodyArea) -> TemperatureSensitivity {
        switch area {
        case .head: return headSensitivity
        case .arms: return armsSensitivity
        case .torso: return torsoSensitivity
        case .pelvis: return pelvisSensitivity
        case .legs: return legsSensitivity
        case .feet: return feetSensitivity
        }
    }
    
    private func description(for area: BodyArea) -> String {
        switch area {
        case .head: return "Kopfbedeckung, Schals, Mützen".localized
        case .arms: return "Ärmellänge bei Shirts & Pullis".localized
        case .torso: return "Unterhemden & zusätzliche Schichten".localized
        case .pelvis: return "Intimbereich- & Hintern-Schutz".localized
        case .legs: return "Hosen-Dicke & kurze vs. lange Hosen".localized
        case .feet: return "Warme Wintersocken, dicke Sohlen".localized
        }
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}
