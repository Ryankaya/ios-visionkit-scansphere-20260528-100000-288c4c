import SwiftUI
import VisionKit
import Vision

struct CodeScannerView: View {
    @StateObject private var viewModel = CodeScannerViewModel()
    @ObservedObject var vaultViewModel: ScanVaultViewModel
    @State private var showSaveSheet = false

    var body: some View {
        ZStack {
            if viewModel.isScannerAvailable {
                cameraLayer
            } else {
                unavailableView
            }
        }
        .onAppear { viewModel.startScanning() }
        .onDisappear { viewModel.stopScanning() }
        .sheet(isPresented: Binding(
            get: { viewModel.lastScannedCode != nil },
            set: { if !$0 { viewModel.dismissAndRescan() } }
        )) {
            if let code = viewModel.lastScannedCode {
                ScannedCodeSheet(code: code, vaultViewModel: vaultViewModel) {
                    viewModel.dismissAndRescan()
                }
            }
        }
    }

    private var cameraLayer: some View {
        ZStack {
            CodeScannerRepresentable(viewModel: viewModel)
                .ignoresSafeArea()

            VStack {
                scanHeader
                Spacer()
                scanFrame
                Spacer()
                scanFooter
            }
        }
    }

    private var scanHeader: some View {
        VStack(spacing: 4) {
            Text("Code Scanner")
                .font(.headline).bold()
                .foregroundColor(.white)
            Text("Point at any barcode or QR code")
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.top, 16)
        .padding(.horizontal)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [.black.opacity(0.7), .clear], startPoint: .top, endPoint: .bottom)
        )
    }

    private var scanFrame: some View {
        RoundedRectangle(cornerRadius: 20)
            .stroke(
                LinearGradient(colors: [.orange, .yellow], startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 3
            )
            .frame(width: 260, height: 200)
            .overlay(cornerMarkers)
            .overlay(
                Image(systemName: "barcode.viewfinder")
                    .font(.system(size: 40))
                    .foregroundColor(.white.opacity(0.3))
            )
            .shadow(color: .orange.opacity(0.5), radius: 12)
    }

    private var cornerMarkers: some View {
        ZStack {
            CornerMarker(corner: .topLeft).foregroundColor(.orange)
            CornerMarker(corner: .topRight).foregroundColor(.orange)
            CornerMarker(corner: .bottomLeft).foregroundColor(.orange)
            CornerMarker(corner: .bottomRight).foregroundColor(.orange)
        }
    }

    private var scanFooter: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(SymbologyGroup.allCases) { group in
                    symbologyChip(group)
                }
            }
            Text("Supports QR, EAN-13, Code128, PDF417, Aztec, Data Matrix")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        )
    }

    private func symbologyChip(_ group: SymbologyGroup) -> some View {
        Text(group.label)
            .font(.caption2).bold()
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.orange.opacity(0.3), in: Capsule())
            .foregroundColor(.white)
    }

    private var unavailableView: some View {
        VStack(spacing: 20) {
            Image(systemName: "barcode.viewfinder")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("Scanner Unavailable")
                .font(.title2).bold()
            Text("Code scanning requires a physical iOS device with a camera.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    enum SymbologyGroup: String, CaseIterable, Identifiable {
        case qr = "QR"
        case ean = "EAN"
        case code = "CODE"
        case pdf = "PDF417"

        var id: String { rawValue }
        var label: String { rawValue }
    }
}

struct ScannedCodeSheet: View {
    let code: CodeScannerViewModel.ScannedCode
    let vaultViewModel: ScanVaultViewModel
    let onDismiss: () -> Void

    @State private var selectedCategory: ScanResult.UserCategory = .uncategorized
    @State private var saved = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                codeHeader
                codeContent
                Spacer()
                actionButtons
            }
            .navigationTitle("Scanned Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Rescan") { onDismiss() }
                }
            }
        }
    }

    private var codeHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 80, height: 80)
                Image(systemName: code.icon)
                    .font(.system(size: 36))
                    .foregroundColor(.orange)
            }
            Text(code.displayTitle)
                .font(.title2).bold()
            Text(code.symbology)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.15), in: Capsule())
        }
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private var codeContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Content")
                .font(.subheadline).bold()
                .foregroundColor(.secondary)

            Text(code.payload)
                .font(.body)
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

            if let url = URL(string: code.payload), UIApplication.shared.canOpenURL(url) {
                Button {
                    UIApplication.shared.open(url)
                } label: {
                    Label("Open URL", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }

            Picker("Category", selection: $selectedCategory) {
                ForEach(ScanResult.UserCategory.allCases) { cat in
                    Label(cat.rawValue, systemImage: cat.systemImage).tag(cat)
                }
            }
            .pickerStyle(.menu)
            .padding(.vertical, 4)
        }
        .padding(.horizontal)
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                UIPasteboard.general.string = code.payload
            } label: {
                Label("Copy", systemImage: "doc.on.clipboard")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.secondary)

            Button {
                let result = ScanResult.fromBarcode(
                    content: code.payload,
                    symbology: code.symbology
                )
                vaultViewModel.save(result: result)
                saved = true
            } label: {
                Label(saved ? "Saved!" : "Save to Vault", systemImage: saved ? "checkmark" : "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .disabled(saved)
        }
        .padding()
    }
}

private struct CornerMarker: View {
    enum Corner { case topLeft, topRight, bottomLeft, bottomRight }
    let corner: Corner
    let size: CGFloat = 20
    let lineWidth: CGFloat = 3

    var body: some View {
        GeometryReader { geo in
            Path { path in
                let w = geo.size.width, h = geo.size.height
                switch corner {
                case .topLeft:
                    path.move(to: CGPoint(x: 0, y: size))
                    path.addLine(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: size, y: 0))
                case .topRight:
                    path.move(to: CGPoint(x: w - size, y: 0))
                    path.addLine(to: CGPoint(x: w, y: 0))
                    path.addLine(to: CGPoint(x: w, y: size))
                case .bottomLeft:
                    path.move(to: CGPoint(x: 0, y: h - size))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.addLine(to: CGPoint(x: size, y: h))
                case .bottomRight:
                    path.move(to: CGPoint(x: w - size, y: h))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: w, y: h - size))
                }
            }
            .stroke(style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
    }
}
