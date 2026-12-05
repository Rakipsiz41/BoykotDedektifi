import SwiftUI

struct BrandRow: View {
    let brand: Brand
    let categoryNames: [String]

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.boycottRed.opacity(0.11))
                Text(brand.initial)
                    .font(.headline)
                    .foregroundColor(.boycottRed)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(brand.name)
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .lineLimit(1)

                if !categoryNames.isEmpty {
                    Text(categoryNames.joined(separator: " • "))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            StatusBadge(text: brand.statusLabel)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(brand.name), \(brand.statusLabel), \(categoryNames.joined(separator: ", "))"
        )
    }
}
