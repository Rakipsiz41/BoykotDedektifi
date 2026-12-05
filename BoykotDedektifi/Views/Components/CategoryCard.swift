import SwiftUI

struct CategoryCard: View {
    let category: BoycottCategory
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: CategoryIcon.symbol(for: category.id))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.boycottRed)
                    .frame(width: 36, height: 36)
                    .background(Color.boycottRed.opacity(0.10))
                    .clipShape(Circle())
                Spacer(minLength: 0)
            }

            Text(category.name)
                .font(.subheadline)
                .fontWeight(.semibold)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .foregroundColor(.primary)

            Text("\(count) marka")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
    }
}
