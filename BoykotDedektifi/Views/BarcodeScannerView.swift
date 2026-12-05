import SwiftUI
import AVFoundation
import UIKit

struct BarcodeScannerView: View {
    @EnvironmentObject private var store: DatasetStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var scanner = BarcodeScannerController()
    @State private var lookup: LookupState = .idle
    @State private var showManualEntry = false
    @State private var lookupTask: Task<Void, Never>?

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                if scanner.permission == .authorized {
                    CameraPreview(session: scanner.session)
                        .ignoresSafeArea()
                    scannerOverlay
                } else {
                    permissionStateView
                }

                if case .loading(let code) = lookup {
                    loadingOverlay(code: code)
                }
                if case .result(let product, let matches) = lookup {
                    resultOverlay(product: product, matches: matches)
                }
                if case .error(let message) = lookup {
                    errorOverlay(message: message)
                }
            }
            .navigationTitle("Barkod Tara")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Kapat") { dismiss() }
                        .foregroundColor(.white)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showManualEntry = true
                    } label: {
                        Image(systemName: "keyboard")
                            .foregroundColor(.white)
                    }
                    .accessibilityLabel("Barkodu elle gir")
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            scanner.start()
        }
        .onDisappear {
            scanner.stop()
            lookupTask?.cancel()
        }
        .onChange(of: scanner.scannedCode) { code in
            guard let code, !code.isEmpty else { return }
            lookupBarcode(code)
        }
        .onChange(of: showManualEntry) { isPresented in
            if isPresented {
                scanner.stop()
            } else if case .idle = lookup {
                scanner.resumeScanning()
            }
        }
        .sheet(isPresented: $showManualEntry) {
            ManualBarcodeEntryView { code in
                lookupBarcode(code)
            }
        }
    }

    private var scannerOverlay: some View {
        GeometryReader { geometry in
            VStack {
                Text("Ürünün barkodunu çerçeveye hizala")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.48))
                    .clipShape(Capsule())
                    .padding(.top, 14)

                Spacer()

                let frameWidth = min(geometry.size.width - 64, 260)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white, lineWidth: 3)
                    .frame(width: frameWidth, height: frameWidth * 0.58)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.boycottRed.opacity(0.85), lineWidth: 1)
                            .padding(4)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 12)

                Spacer()

                VStack(spacing: 9) {
                    Button {
                        showManualEntry = true
                    } label: {
                        Label("Barkodu elle gir", systemImage: "keyboard")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Capsule())
                    }
                    Text("Kamera yalnızca barkod okumak için kullanılır; görüntü kaydedilmez.")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(.bottom, 18)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var permissionStateView: some View {
        switch scanner.permission {
        case .unknown:
            VStack(spacing: 10) {
                ProgressView()
                    .tint(.white)
                Text("Kamera hazırlanıyor…")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.8))
            }
        case .denied:
            cameraMessage(
                icon: "camera.fill",
                title: "Kamera izni gerekli",
                message: "Barkod taramak için iOS Ayarlar > Boykot Dedektifi bölümünden kamera iznini açın. Dilerseniz barkodu elle girebilirsiniz."
            )
        case .unavailable:
            cameraMessage(
                icon: "camera.metering.unknown",
                title: "Kamera kullanılamıyor",
                message: scanner.errorMessage ?? "Bu cihazda kamera açılamadı. Barkodu elle girerek devam edebilirsiniz."
            )
        case .authorized:
            EmptyView()
        }
    }

    private func cameraMessage(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .light))
                .foregroundColor(.white)
            Text(title)
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(.white)
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showManualEntry = true
            } label: {
                Label("Barkodu elle gir", systemImage: "keyboard")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.boycottRed)
                    .clipShape(Capsule())
            }
            if scanner.permission == .denied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("Ayarları aç")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                }
            }
        }
        .padding(.horizontal, 30)
    }

    private func loadingOverlay(code: String) -> some View {
        VStack(spacing: 10) {
            ProgressView()
                .tint(.white)
            Text("Ürün sorgulanıyor…")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
            Text(code)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.white.opacity(0.65))
        }
        .padding(20)
        .background(Color.black.opacity(0.78))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func resultOverlay(product: BarcodeProduct, matches: [Brand]) -> some View {
        VStack(spacing: 0) {
            Spacer()
            ScrollView {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: matches.isEmpty ? "questionmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(matches.isEmpty ? .orange : .boycottRed)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(matches.isEmpty ? "Boykot listesinde eşleşme yok" : "Boykot listesinde")
                                .font(.system(size: 17, weight: .bold))
                            Text(product.productName)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }

                    if !product.brandNames.isEmpty {
                        Text("Ürün markası: \(product.brandNames.joined(separator: ", "))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Link(destination: AppConfig.openFoodFactsURL) {
                        Text("Ürün bilgisi: Open Food Facts (ODbL)")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }

                    if matches.isEmpty {
                        Text("Bu barkod boykot listesindeki bir markayla eşleşmedi. Bu sonuç markanın temiz olduğu anlamına gelmez; güncel listeyi kaynaktan kontrol edin.")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Link(destination: AppConfig.sourceSiteURL) {
                            Label("boykot.co'da kontrol et", systemImage: "safari")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.boycottRed)
                        }
                    } else {
                        ForEach(matches.prefix(4)) { brand in
                            NavigationLink(destination: BrandDetailView(brand: brand)) {
                                BrandRow(
                                    brand: brand,
                                    categoryNames: store.categoryNames(for: brand)
                                )
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            retryScan()
                        } label: {
                            Label("Tekrar tara", systemImage: "barcode.viewfinder")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 9)
                                .background(Color.boycottRed)
                                .clipShape(Capsule())
                        }
                        Button {
                            showManualEntry = true
                        } label: {
                            Text("Elle gir")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.boycottRed)
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(15)
            }
            .frame(maxHeight: 390)
            .background(Color.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(14)
        }
        .background(Color.black.opacity(0.35).ignoresSafeArea())
    }

    private func errorOverlay(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 28))
                .foregroundColor(.orange)
            Text("Ürün sorgulanamadı")
                .font(.system(size: 17, weight: .bold))
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button("Tekrar dene") {
                    retryScan()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.boycottRed)
                .clipShape(Capsule())

                Button("Elle gir") {
                    showManualEntry = true
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.boycottRed)
            }
        }
        .padding(20)
        .frame(maxWidth: 300)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(20)
    }

    private func lookupBarcode(_ raw: String) {
        let code = raw.filter(\.isNumber)
        guard code.count >= 8, code.count <= 14 else {
            lookup = .error("Barkod 8–14 haneli bir sayı olmalı.")
            return
        }
        lookupTask?.cancel()
        scanner.stop()
        lookup = .loading(code)
        lookupTask = Task { @MainActor in
            do {
                let product = try await OpenFoodFactsService().lookup(barcode: code)
                guard !Task.isCancelled else { return }
                let matches = store.matchedBrands(for: product)
                if matches.isEmpty {
                    Haptics.warning()
                } else {
                    Haptics.success()
                }
                lookup = .result(product, matches)
            } catch {
                guard !Task.isCancelled else { return }
                let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                lookup = .error(message)
            }
        }
    }

    private func retryScan() {
        lookupTask?.cancel()
        lookup = .idle
        scanner.resumeScanning()
    }
}

private struct ManualBarcodeEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    let onSubmit: (String) -> Void

    init(onSubmit: @escaping (String) -> Void) {
        self.onSubmit = onSubmit
    }

    private var cleanedCode: String {
        code.filter(\.isNumber)
    }

    private var isValid: Bool {
        cleanedCode.count >= 8 && cleanedCode.count <= 14
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("8–14 haneli barkod", text: $code)
                        .keyboardType(.numberPad)
                        .font(.system(size: 18, design: .monospaced))
                } header: {
                    Text("Barkod numarası")
                        .textCase(nil)
                } footer: {
                    Text("Kamera kullanılamıyorsa ürünün barkod numarasını yazabilirsin. Barkod yalnızca ürün sorgusu için kullanılır.")
                }

                Section {
                    Button {
                        onSubmit(cleanedCode)
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Ürünü ara", systemImage: "magnifyingglass")
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                        }
                    }
                    .disabled(!isValid)
                }
            }
            .navigationTitle("Barkodu elle gir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

private enum LookupState {
    case idle
    case loading(String)
    case result(BarcodeProduct, [Brand])
    case error(String)
}

enum CameraPermission: Equatable {
    case unknown
    case authorized
    case denied
    case unavailable
}

final class BarcodeScannerController: NSObject, ObservableObject, AVCaptureMetadataOutputObjectsDelegate {
    let session = AVCaptureSession()

    @Published private(set) var permission: CameraPermission = .unknown
    @Published private(set) var scannedCode: String?
    @Published private(set) var errorMessage: String?

    private let sessionQueue = DispatchQueue(label: "com.boykot.dedektifi.camera")
    private var isConfigured = false

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard let self else { return }
                if granted {
                    self.configureAndStart()
                } else {
                    DispatchQueue.main.async {
                        self.permission = .denied
                    }
                }
            }
        case .denied, .restricted:
            permission = .denied
        @unknown default:
            permission = .denied
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    func resumeScanning() {
        scannedCode = nil
        sessionQueue.async { [weak self] in
            guard let self, self.isConfigured, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    private func configureAndStart() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.isConfigured {
                if !self.session.isRunning {
                    self.session.startRunning()
                }
                return
            }

            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input)
            else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    self.permission = .unavailable
                    self.errorMessage = "Bu cihazda kullanılabilir bir kamera bulunamadı."
                }
                return
            }
            self.session.addInput(input)

            let output = AVCaptureMetadataOutput()
            guard self.session.canAddOutput(output) else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    self.permission = .unavailable
                    self.errorMessage = "Barkod okuyucu başlatılamadı."
                }
                return
            }
            self.session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            let desired: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce, .code128, .code39, .itf14]
            output.metadataObjectTypes = desired.filter { output.availableMetadataObjectTypes.contains($0) }

            self.session.commitConfiguration()
            self.isConfigured = true
            self.session.startRunning()
            DispatchQueue.main.async {
                self.permission = .authorized
            }
        }
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard scannedCode == nil,
              let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = object.stringValue
        else {
            return
        }
        scannedCode = value
        Haptics.success()
        stop()
    }

    deinit {
        if session.isRunning {
            session.stopRunning()
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        view.videoPreviewLayer.connection?.videoOrientation = .portrait
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        videoPreviewLayer.frame = bounds
    }
}
