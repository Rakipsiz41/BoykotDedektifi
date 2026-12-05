import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationView {
                SearchView()
            }
            .navigationViewStyle(.stack)
            .tabItem {
                Label("Ara", systemImage: "magnifyingglass")
            }

            NavigationView {
                CategoryListView()
            }
            .navigationViewStyle(.stack)
            .tabItem {
                Label("Kategoriler", systemImage: "square.grid.2x2")
            }

            NavigationView {
                SettingsView()
            }
            .navigationViewStyle(.stack)
            .tabItem {
                Label("Ayarlar", systemImage: "gearshape")
            }
        }
        .accentColor(.boycottRed)
    }
}
