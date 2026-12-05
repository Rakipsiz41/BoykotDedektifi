import SwiftUI

struct StatusBadge: View {
    let text: String
    var color: Color = .boycottRed

    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.bold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundColor(color)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
            .accessibilityLabel(text)
    }
}
