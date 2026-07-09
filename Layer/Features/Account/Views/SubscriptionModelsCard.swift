import SwiftUI

struct SubscriptionModelsCard: View {
    @Binding var subscriptionModel: String
    @Binding var showingPaywall: Bool
    @Binding var showingCustomerCenter: Bool
    
    @ObservedObject private var subManager = SubscriptionManager.shared
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SketchedLabel(title: "ABONNEMENT".localized, iconName: "sparkles", color: .yellow, size: 14, font: .system(size: 10, weight: .bold))
            
            if subManager.isPro || subManager.isPlus {
                // Member View (Pro or Plus)
                let tierName = subManager.isPro ? "Layer Pro Mitglied".localized : "Layer Plus Mitglied".localized
                let tierColor = subManager.isPro ? Color.yellow : Color.blue
                let tierDesc = subManager.isPro ? "Premium-Features freigeschaltet".localized : "Plus-Features freigeschaltet".localized
                
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 24))
                            .foregroundColor(tierColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tierName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(tierColor)
                            Text(tierDesc)
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        Spacer()
                    }
                    .padding(.bottom, 4)
                    
                    Button(action: {
                        hapticFeedback(.medium)
                        showingCustomerCenter = true
                    }) {
                        Text("Abonnement verwalten".localized)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(tierColor)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .background(Color.white.opacity(0.04))
                .cornerRadius(12)
            } else {
                // Free Member View / Option to Upgrade
                VStack(alignment: .leading, spacing: 10) {
                    Text("Du nutzt aktuell die kostenlose Version. Upgrade auf Pro für unbegrenzte Outfits und Kleiderschrank.".localized)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.7))
                        .lineLimit(2)
                        .padding(.bottom, 4)
                    
                    HStack(spacing: 8) {
                        Button(action: {
                            hapticFeedback(.medium)
                            // Free is active
                        }) {
                            Text("Free")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.white.opacity(0.05))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: {
                            hapticFeedback(.medium)
                            showingPaywall = true
                        }) {
                            Text("Upgrade auf Pro".localized)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.yellow)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .yellow)
    }
}
