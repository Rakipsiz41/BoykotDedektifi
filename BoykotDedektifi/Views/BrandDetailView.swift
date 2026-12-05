import SwiftUI

struct BrandDetailView: View {
    let brand: Brand
    @EnvironmentObject private var store: DatasetStore

    @State private var showingShareSheet = false

    private var categoryNames: [String] {
        store.categoryNames(for: brand)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                headerCard
                reasonCard
                if !categoryNames.isEmpty {
                    categoriesCard
                }
                sourceButton
                disclaimer
            }
            .padding(16)
        }
        .background(Color.groupedBackground)
        .navigationTitle(brand.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Markayı paylaş")
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            ActivityView(activityItems: [shareText])
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.boycottRed)
                    Text(brand.initial)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                .frame(width: 56, height: 56)

                VStack(alignment: .leading, spacing: 6) {
                    Text(brand.name)
                        .font(.title3)
                        .fontWeight(.bold)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    StatusBadge(
                        text: brand.isBoycott ? "BOYKOT LİSTESİNDE" : brand.statusLabel
                    )
                }

                Spacer(minLength: 0)
            }

            if !categoryNames.isEmpty {
                Text(categoryNames.joined(separator: " • "))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.boycottRed.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.boycottRed.opacity(0.16), lineWidth: 0.5)
        )
    }

    private var reasonCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Neden listede?", systemImage: "info.circle.fill")
                .font(.headline)
                .foregroundColor(.primary)

            Text(
                brand.description.isEmpty
                    ? "Bu marka için kısa bir açıklama yok. Gerekçe ve kanıtlar için boykot.co sayfasını inceleyin."
                    : brand.description
            )
            .font(.subheadline)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Kategoriler", systemImage: "tag.fill")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categoryNames, id: \.self) { name in
                        Text(name)
                            .font(.caption)
                            .fontWeight(.medium)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .foregroundColor(.boycottRed)
                            .background(Color.boycottRed.opacity(0.10))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var sourceButton: some View {
        if let url = brand.sourceLink {
            Link(destination: url) {
                HStack {
                    Image(systemName: "safari.fill")
                    Text("boykot.co'da incele")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .padding(14)
                .background(Color.boycottRed)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private var disclaimer: some View {
        Text("Bu uygulama boykot.co ile resmî olarak bağlantılı değildir. Liste sürekli güncellenir; kesin bilgi için kaynak sayfayı kontrol edin.")
            .font(.caption2)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
    }

    private var shareText: String {
        var parts = ["\(brand.name) boykot listesinde."]
        if !brand.description.isEmpty {
            parts.append(brand.description)
        }
        if let url = brand.sourceLink {
            parts.append("Kaynak: \(url.absoluteString)")
        }
        parts.append("Boykot Dedektifi")
        return parts.joined(separator: "\n\n")
    }
}
