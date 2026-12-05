import SwiftUI
import UIKit

struct SearchView: View {
    @EnvironmentObject private var store: DatasetStore
    @EnvironmentObject private var network: NetworkMonitor

    @State private var query = ""
    @State private var selectedCategoryID: String?
    @State private var showingScanner = false

    private var results: [Brand] {
        store.search(query: query, categoryID: selectedCategoryID)
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isFiltering: Bool {
        !trimmedQuery.isEmpty || selectedCategoryID != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            statusBanner
            categoryFilter
            content
        }
        .navigationTitle("Boykot Dedektifi")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Marka veya ürün ara"
        )
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    showingScanner = true
                } label: {
                    Image(systemName: "barcode.viewfinder")
                }
                .accessibilityLabel("Barkod tara")
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { _ = await store.refresh(trigger: .manual) }
                } label: {
                    if store.isRefreshing {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .disabled(store.isRefreshing)
                .accessibilityLabel("Listeyi güncelle")
            }
        }
        .sheet(isPresented: $showingScanner) {
            BarcodeScannerView()
                .environmentObject(store)
        }
    }

    @ViewBuilder
    private var statusBanner: some View {
        if store.isRefreshing {
            UpdateBanner(text: "Liste güncelleniyor…", style: .progress)
        } else if let error = store.errorMessage {
            UpdateBanner(text: error, style: .error) {
                Task { _ = await store.refresh(trigger: .manual) }
            }
        } else if !network.isConnected {
            UpdateBanner(text: "Çevrimdışısın. Cihazdaki liste kullanılıyor.", style: .error)
        }
    }

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "Tümü", isSelected: selectedCategoryID == nil) {
                    selectedCategoryID = nil
                }

                ForEach(store.categories) { category in
                    FilterChip(
                        title: category.name,
                        isSelected: selectedCategoryID == category.id
                    ) {
                        selectedCategoryID = category.id
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(UIColor.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(Color.primary.opacity(0.08)),
            alignment: .bottom
        )
    }

    @ViewBuilder
    private var content: some View {
        if store.brandCount == 0 {
            EmptyStateView(
                icon: "tray",
                title: "Liste yüklenemedi",
                message: "Yerleşik boykot listesi okunamadı. Uygulamayı yeniden başlatmayı deneyin.",
                actionTitle: "Tekrar Dene",
                action: {
                    Task { _ = await store.refresh(trigger: .manual) }
                }
            )
        } else if results.isEmpty {
            emptyResultsView
        } else {
            brandList
        }
    }

    @ViewBuilder
    private var emptyResultsView: some View {
        if isFiltering {
            EmptyStateView(
                icon: "magnifyingglass",
                title: "Sonuç bulunamadı",
                message: emptyMessage,
                actionTitle: "Filtreyi temizle"
            ) {
                query = ""
                selectedCategoryID = nil
            }
        } else {
            EmptyStateView(
                icon: "magnifyingglass",
                title: "Sonuç bulunamadı",
                message: emptyMessage
            )
        }
    }

    private var emptyMessage: String {
        if trimmedQuery.isEmpty {
            return "Bu kategoride gösterilecek marka yok."
        }
        return "“\(trimmedQuery)” boykot listesinde bulunamadı. Liste sürekli güncellenir; emin olmak için boykot.co üzerinden kontrol edebilirsiniz."
    }

    private var brandList: some View {
        List {
            Section {
                ForEach(results) { brand in
                    NavigationLink(destination: BrandDetailView(brand: brand)) {
                        BrandRow(
                            brand: brand,
                            categoryNames: store.categoryNames(for: brand)
                        )
                    }
                }
            } header: {
                HStack {
                    Text(isFiltering ? "\(results.count) sonuç" : "\(results.count) marka")
                    Spacer()
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(nil)
            } footer: {
                Text("Liste boykot.co'dan alınır. Emin olmadığınız durumlarda kaynak sayfayı kontrol edin.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(.plain)
        .refreshable {
            _ = await store.refresh(trigger: .pullToRefresh)
        }
    }
}
