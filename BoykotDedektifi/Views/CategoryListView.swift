import SwiftUI

struct CategoryListView: View {
    @EnvironmentObject private var store: DatasetStore

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            if store.categories.isEmpty {
                EmptyStateView(
                    icon: "square.grid.2x2",
                    title: "Kategori bulunamadı",
                    message: "Boykot listesi henüz yüklenmedi."
                )
                .frame(minHeight: 420)
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(store.categories) { category in
                        NavigationLink(destination: CategoryBrandsView(category: category)) {
                            CategoryCard(
                                category: category,
                                count: store.brandCount(in: category.id)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
        .background(Color.groupedBackground)
        .navigationTitle("Kategoriler")
        .navigationBarTitleDisplayMode(.inline)
    }
}
