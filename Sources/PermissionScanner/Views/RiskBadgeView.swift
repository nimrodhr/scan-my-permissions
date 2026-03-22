import SwiftUI

/// A compact colored capsule showing a risk level.
struct RiskBadgeView: View {
    let level: RiskLevel

    var body: some View {
        Text(level.displayName)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(level.color.opacity(0.15))
            .foregroundStyle(level.color)
            .clipShape(Capsule())
    }
}
