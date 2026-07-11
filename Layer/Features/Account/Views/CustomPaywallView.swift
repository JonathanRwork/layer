import SwiftUI
import StoreKit

struct CustomPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subManager = SubscriptionManager.shared
    
    @State private var selectedTier: SubscriptionTier = .pro
    @State private var isYearly: Bool = true
    @State private var errorMessage: String? = nil
    
    enum SubscriptionTier {
        case plus
        case pro
    }
    
    // Dynamic price helper
    private func getPriceString(for productId: String, fallback: String) -> String {
        if let product = subManager.product(for: productId) {
            return product.displayPrice
        }
        return fallback
    }
    
    var body: some View {
        ZStack {
            // Premium background with auroras and floating particles
            WardrobeSketchBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Header
                HStack {
                    Spacer()
                    Button(action: {
                        HapticHelper.triggerLight()
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)
                .padding(.top, 10)
                
                VStack(spacing: 6) {
                    Text("Upgrade dein Style-Game".localized)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    
                    Text("Schalte unbegrenzte KI-Outfit-Empfehlungen und eine endlose Garderobe frei.".localized)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                
                // Monthly vs Yearly Switcher
                HStack(spacing: 0) {
                    Button(action: {
                        HapticHelper.triggerSelection()
                        isYearly = false
                    }) {
                        Text("Monatlich".localized)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(isYearly ? .white.opacity(0.5) : .black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(isYearly ? Color.clear : Color.white)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: {
                        HapticHelper.triggerSelection()
                        isYearly = true
                    }) {
                        HStack(spacing: 4) {
                            Text("Jährlich".localized)
                            Text("(-17%)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(isYearly ? .black.opacity(0.7) : .yellow)
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(isYearly ? .black : .white.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(isYearly ? Color.white : Color.clear)
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
                .padding(4)
                .background(Color.white.opacity(0.08))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Tiers: Plus vs Pro Card Stack
                VStack(spacing: 16) {
                    // Layer Plus Card
                    Button(action: {
                        HapticHelper.triggerSelection()
                        selectedTier = .plus
                    }) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                SketchedLabel(
                                    title: "LAYER PLUS",
                                    iconName: "sparkles",
                                    color: .blue,
                                    size: 12,
                                    font: .system(size: 9, weight: .bold)
                                )
                                Spacer()
                                if selectedTier == .plus {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                }
                            }
                            
                            HStack(alignment: .bottom, spacing: 4) {
                                let priceId = isYearly ? "de.jbrapp.layer.subscription_yearly_plus" : "de.jbrapp.layer.subscription_monthly_plus"
                                let priceVal = getPriceString(for: priceId, fallback: isYearly ? "39,99 €" : "3,99 €")
                                Text(priceVal)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.white)
                                Text(isYearly ? "/ Jahr".localized : "/ Monat".localized)
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.6))
                                    .padding(.bottom, 2)
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                FeatureRow(text: "Bis zu 100 Kleidungsstücke".localized, isChecked: true)
                                FeatureRow(text: "10 tägliche KI-Outfits (Nvidia)".localized, isChecked: true)
                                FeatureRow(text: "Einfacheres KI-Modell (langsamere Inferenz)".localized, isChecked: true)
                                FeatureRow(text: "Basis Wetter-Empfehlungen".localized, isChecked: true)
                            }
                        }
                        .sketchedCard(padding: 16, accentColor: selectedTier == .plus ? .blue : .white.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                    
                    // Layer Pro Card (Best Value)
                    Button(action: {
                        HapticHelper.triggerSelection()
                        selectedTier = .pro
                    }) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                SketchedLabel(
                                    title: "LAYER PRO (BEST VALUE)".localized,
                                    iconName: "crown.fill",
                                    color: .yellow,
                                    size: 12,
                                    font: .system(size: 9, weight: .bold)
                                )
                                Spacer()
                                if selectedTier == .pro {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.yellow)
                                }
                            }
                            
                            HStack(alignment: .bottom, spacing: 4) {
                                let priceId = isYearly ? "de.jbrapp.layer.subscription_yearly_pro" : "de.jbrapp.layer.subscription_monthly_pro"
                                let priceVal = getPriceString(for: priceId, fallback: isYearly ? "99,99 €" : "9,99 €")
                                Text(priceVal)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.white)
                                Text(isYearly ? "/ Jahr".localized : "/ Monat".localized)
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.6))
                                    .padding(.bottom, 2)
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                FeatureRow(text: "Unendliche Garderobe".localized, isChecked: true)
                                FeatureRow(text: "Unbegrenzte KI-Outfits (Gemini)".localized, isChecked: true)
                                FeatureRow(text: "Premium KI-Modell (superschnelle Inferenz)".localized, isChecked: true)
                                FeatureRow(text: "Exklusive Maskottchen-Stile".localized, isChecked: true)
                                FeatureRow(text: "Frühzeitiger Zugang zu Trends".localized, isChecked: true)
                            }
                        }
                        .sketchedCard(padding: 16, accentColor: selectedTier == .pro ? .yellow : .white.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Purchase Button
                VStack(spacing: 12) {
                    if let err = errorMessage ?? subManager.purchaseError?.localizedDescription {
                        Text(err)
                            .font(.system(size: 11))
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    
                    Button(action: {
                        HapticHelper.triggerHeavy()
                        executePurchase()
                    }) {
                        HStack {
                            if subManager.isPurchasing {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                    .padding(.trailing, 6)
                            }
                            Text(subManager.isPurchasing ? "Wird verarbeitet...".localized : "Jetzt abonnieren".localized)
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedTier == .pro ? Color.yellow : Color.blue)
                        )
                    }
                    .disabled(subManager.isPurchasing)
                    .buttonStyle(.premiumScale)
                    .padding(.horizontal)
                    
                    // Restore Purchases
                    Button(action: {
                        HapticHelper.triggerMedium()
                        Task {
                            do {
                                try await subManager.restorePurchases()
                            } catch {}
                        }
                    }) {
                        Text("Käufe wiederherstellen".localized)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .disabled(subManager.isPurchasing)
                    .buttonStyle(.plain)
                    
                    HStack(spacing: 16) {
                        Link("Datenschutz", destination: URL(string: "https://www.jbrapp.de/layer/datenschutz.html?v=2")!)
                        Link("Nutzungsbedingungen", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    }
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.top, 8)
                }
                .padding(.bottom, 24)
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: subManager.isPro) { _, isPro in
            if isPro {
                dismiss()
            }
        }
        .onChange(of: subManager.isPlus) { _, isPlus in
            if isPlus {
                dismiss()
            }
        }
    }
    
    private func executePurchase() {
        errorMessage = nil
        let identifier: String
        switch selectedTier {
        case .plus:
            identifier = isYearly ? "de.jbrapp.layer.subscription_yearly_plus" : "de.jbrapp.layer.subscription_monthly_plus"
        case .pro:
            identifier = isYearly ? "de.jbrapp.layer.subscription_yearly_pro" : "de.jbrapp.layer.subscription_monthly_pro"
        }
        
        guard let product = subManager.product(for: identifier) else {
            #if DEBUG
            print("Failed to find product for \(identifier).")
            #endif
            errorMessage = "Fehler: Produkt '\(identifier)' nicht in StoreKit geladen."
            return
        }
        
        Task {
            do {
                _ = try await subManager.purchase(product: product)
            } catch {
                #if DEBUG
                print("Purchase error: \(error.localizedDescription)")
                #endif
                errorMessage = error.localizedDescription
            }
        }
    }
}

struct FeatureRow: View {
    let text: String
    let isChecked: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 14))
                .foregroundColor(isChecked ? .green : .white.opacity(0.3))
            
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.8))
            Spacer()
        }
    }
}
