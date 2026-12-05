import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var store: DatasetStore
    @EnvironmentObject private var network: NetworkMonitor

    @State private var showingResetConfirmation = false
    @State private var dataURLDraft = ""
    @State private var dataURLValidationError: String?
    @State private var hasLoadedDraft = false

    var body: some View {
        Form {
            dataSection
            autoUpdateSection
            advancedSection
            privacySection
            aboutSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: loadDraftIfNeeded)
        .onChange(of: dataURLDraft) { _ in
            dataURLValidationError = nil
        }
        .confirmationDialog(
            "Yerleşik listeye dönülsün mü?",
            isPresented: $showingResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Yerleşik listeye dön", role: .destructive) {
                store.resetToBundledData()
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("İndirilen güncel liste silinir. Uygulama paketindeki liste kullanılır. Liste daha sonra yeniden indirilebilir.")
        }
    }

    private var dataSection: some View {
        Section {
            HStack {
                Text("Durum")
                Spacer()
                Text(store.sourceText)
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Marka")
                Spacer()
                Text("\(store.brandCount)")
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Kategori")
                Spacer()
                Text("\(store.categoryCount)")
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Son güncelleme")
                Spacer()
                Text(store.lastUpdatedText)
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Son kontrol")
                Spacer()
                Text(store.lastCheckedText)
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Boyut")
                Spacer()
                Text(store.dataSizeText)
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Bağlantı")
                Spacer()
                Text(network.statusText)
                    .foregroundColor(.secondary)
            }

            Button {
                Task { _ = await store.refresh(trigger: .manual) }
            } label: {
                HStack {
                    if store.isRefreshing {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text(store.isRefreshing ? "Güncelleniyor…" : "Şimdi Güncelle")
                }
            }
            .disabled(store.isRefreshing)

            Button(role: .destructive) {
                showingResetConfirmation = true
            } label: {
                Text("Yerleşik listeye dön")
            }
        } header: {
            Text("Veri")
        } footer: {
            if let error = store.errorMessage {
                Text(error)
                    .foregroundColor(.red)
            } else {
                Text("Liste boykot.co'dan alınır ve cihazda saklanır. İnternet yokken yerleşik liste kullanılır.")
            }
        }
    }

    private var autoUpdateSection: some View {
        Section {
            Toggle("Otomatik güncelle", isOn: $settings.settings.autoUpdateEnabled)

            if settings.settings.autoUpdateEnabled {
                Picker("Sıklık", selection: $settings.settings.updateInterval) {
                    ForEach(UpdateInterval.allCases) { interval in
                        Text(interval.title).tag(interval)
                    }
                }
                .pickerStyle(.menu)

                Toggle("Wi-Fi'ye bağlanınca güncelle", isOn: $settings.settings.updateOnWiFi)
                Toggle("Yalnızca Wi-Fi'da güncelle", isOn: $settings.settings.wifiOnly)
                Toggle("Arka planda güncelle", isOn: $settings.settings.backgroundRefreshEnabled)
            }
        } header: {
            Text("Otomatik Güncelleme")
        } footer: {
            if settings.settings.autoUpdateEnabled {
                Text("iOS arka plan güncellemelerini garanti etmez. Uygulama açıldığında, Wi-Fi'ye bağlandığında ve iOS izin verdiğinde liste kontrol edilir. \(settings.settings.updateInterval.detail)")
            } else {
                Text("Otomatik güncelleme kapalı. Listeyi yalnızca elle güncelleyebilirsin.")
            }
        }
    }

    private var advancedSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                TextField("https://ornek.com/brands.json", text: $dataURLDraft)
                    .keyboardType(.URL)
                    .disableAutocorrection(true)
                    .textInputAutocapitalization(.never)
                    .textContentType(.URL)
                    .font(.footnote)

                HStack {
                    Button("Kaydet", action: saveDataURL)
                        .disabled(!canSaveDataURL)

                    Spacer()

                    if settings.settings.dataURLOverride != nil {
                        Button("Varsayılana dön", action: resetDataURL)
                            .foregroundColor(.secondary)
                    }
                }
                .font(.footnote)

                if let dataURLValidationError {
                    Text(dataURLValidationError)
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        } header: {
            Text("Gelişmiş")
        } footer: {
            Text("Veri adresi, boykot.co listesinden üretilen JSON dosyasını göstermelidir. Boş bırakılırsa derleme sırasında ayarlanan adres kullanılır.")
        }
    }

    private var privacySection: some View {
        Section {
            HStack {
                Text("Kamera")
                Spacer()
                Text("Yalnızca barkod")
                    .foregroundColor(.secondary)
            }

            Link(destination: AppConfig.openFoodFactsURL) {
                HStack {
                    Text("Open Food Facts")
                        .foregroundColor(.primary)
                    Spacer()
                    Text("Ürün verisi")
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Link(destination: AppConfig.sourceTermsURL) {
                HStack {
                    Text("Kullanım şartları")
                        .foregroundColor(.primary)
                    Spacer()
                    Text("boykot.co")
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Link(destination: AppConfig.sourcePrivacyURL) {
                HStack {
                    Text("Gizlilik politikası")
                        .foregroundColor(.primary)
                    Spacer()
                    Text("boykot.co")
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text("Gizlilik ve Kaynaklar")
        } footer: {
            Text("Kamera yalnızca barkod okumak için kullanılır; görüntü kaydedilmez veya yüklenmez. Barkod numarası Open Food Facts'e gönderilir. Open Food Facts verileri ODbL lisansı altındadır. Analitik, reklam veya hesap yoktur.")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text("Sürüm")
                Spacer()
                Text(AppConfig.versionText)
                    .foregroundColor(.secondary)
            }

            Link(destination: AppConfig.sourceSiteURL) {
                HStack {
                    Text("Veri kaynağı")
                        .foregroundColor(.primary)
                    Spacer()
                    Text("boykot.co")
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            HStack {
                Text("Gizlilik")
                Spacer()
                Text("İzleme yok")
                    .foregroundColor(.secondary)
            }
        } header: {
            Text("Hakkında")
        } footer: {
            Text("Bu uygulama boykot.co ile resmî olarak bağlantılı değildir. Veriler boykot.co'nun halka açık listelerinden derlenir. Analitik, reklam veya hesap yoktur. Boykot kararlarınızı verirken kaynağı teyit edin.")
        }
    }

    private var canSaveDataURL: Bool {
        let trimmed = dataURLDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = settings.effectiveDataURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed != current || dataURLValidationError != nil
    }

    private func loadDraftIfNeeded() {
        guard !hasLoadedDraft else { return }
        hasLoadedDraft = true
        dataURLDraft = settings.effectiveDataURLString
    }

    private func saveDataURL() {
        let trimmed = dataURLDraft.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.isEmpty {
            settings.resetDataURLOverride()
            dataURLDraft = AppConfig.defaultDataURLString ?? ""
            dataURLValidationError = nil
            Task { _ = await store.refresh(trigger: .manual) }
            return
        }

        guard let url = AppConfig.validatedDataURL(trimmed) else {
            dataURLValidationError = "Geçerli bir https adresi girin."
            return
        }

        settings.settings.dataURLOverride = url.absoluteString
        dataURLValidationError = nil
        Task { _ = await store.refresh(trigger: .manual) }
    }

    private func resetDataURL() {
        settings.resetDataURLOverride()
        dataURLDraft = AppConfig.defaultDataURLString ?? ""
        dataURLValidationError = nil
        Task { _ = await store.refresh(trigger: .manual) }
    }
}
