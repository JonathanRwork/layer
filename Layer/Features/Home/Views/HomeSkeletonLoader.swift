import SwiftUI

struct HomeSkeletonLoader: View {
    var body: some View {
        VStack(spacing: 20) {
            // Skeleton Header
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 140, height: 24)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.05))
                    .frame(width: 220, height: 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .shimmering()
            
            // Skeleton Card 1
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 16) {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 50, height: 50)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 80, height: 20)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.05))
                            .frame(width: 150, height: 12)
                    }
                }
            }
            .sketchedCard(padding: 16, accentColor: .white.opacity(0.15))
            .shimmering()
            
            // Skeleton Card 2
            VStack(alignment: .leading, spacing: 12) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 120, height: 16)
                
                HStack(spacing: 12) {
                    ForEach(0..<4) { _ in
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 80)
                    }
                }
            }
            .sketchedCard(padding: 16, accentColor: .white.opacity(0.15))
            .shimmering()
        }
        .padding(.vertical, 20)
    }
}
