import SwiftUI
import VisionKit

struct LiveScannerView: View {
    @StateObject private var viewModel = LiveScannerViewModel()
    @ObservedObject var vaultViewModel: ScanVaultViewModel
    @State private var showSavedBanner = false
    @State private var showCopiedBanner = false

    var body: some View {
        ZStack {
            if viewModel.isScannerAvailable {
                DataScannerRepresentable(viewModel: viewModel)
                    .ignoresSafeArea()

                overlayControls
            } else {
                unavailableView
            }
        }
        .onAppear { viewModel.startScanning() }
        .onDisappear { viewModel.stopScanning() }
        .alert("Scanner Error", isPresented: .init(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var overlayControls: some View {
        VStack {
            topBar
            Spacer()
            if !viewModel.recognizedItems.isEmpty {
                itemCountBadge
            }
            bottomBar
        }
        .overlay(alignment: .top) {
            if showSavedBanner {
                bannerView(text: "Saved to Vault", icon: "checkmark.circle.fill", color: .green)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            if showCopiedBanner {
                bannerView(text: "Copied to Clipboard", icon: "doc.on.clipboard.fill", color: .blue)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Live Text")
                    .font(.headline).bold()
                    .foregroundColor(.white)
                Text("\(viewModel.recognizedItems.count) items detected")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }
            Spacer()
            scanningIndicator
        }
        .padding(.horizontal)
        .padding(.top, 12)
        .background(
            LinearGradient(
                colors: [.black.opacity(0.7), .clear],
                startPoint: .top, endPoint: .bottom
            )
        )
    }

    private var scanningIndicator: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(viewModel.isScanning ? Color.green : Color.red)
                .frame(width: 8, height: 8)
                .shadow(color: viewModel.isScanning ? .green : .red, radius: 4)
            Text(viewModel.isScanning ? "Scanning" : "Paused")
                .font(.caption).bold()
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var itemCountBadge: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(viewModel.recognizedItems.enumerated()), id: \.offset) { _, item in
                    if case .text(let text) = item {
                        Text(text.transcript)
                            .font(.caption2)
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.ultraThinMaterial, in: Capsule())
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 12) {
            if !viewModel.recognizedItems.isEmpty {
                liveTextPreview
            }
            HStack(spacing: 16) {
                controlButton(icon: "doc.on.clipboard", label: "Copy") {
                    let text = viewModel.captureCurrentText()
                    if !text.isEmpty {
                        UIPasteboard.general.string = text
                        withAnimation { showCopiedBanner = true }
                        Task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            withAnimation { showCopiedBanner = false }
                        }
                    }
                }
                captureButton
                controlButton(icon: "square.and.arrow.down", label: "Save") {
                    let text = viewModel.captureCurrentText()
                    if !text.isEmpty {
                        let result = ScanResult.fromText(content: text)
                        vaultViewModel.save(result: result)
                        withAnimation { showSavedBanner = true }
                        Task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            withAnimation { showSavedBanner = false }
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.8)],
                startPoint: .top, endPoint: .bottom
            )
        )
    }

    private var liveTextPreview: some View {
        Text(viewModel.liveTextSummary)
            .font(.caption)
            .foregroundColor(.white.opacity(0.9))
            .lineLimit(3)
            .padding(10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)
    }

    private var captureButton: some View {
        Button {
            _ = viewModel.captureCurrentText()
        } label: {
            ZStack {
                Circle().fill(.white).frame(width: 64, height: 64)
                Circle().stroke(.white.opacity(0.4), lineWidth: 3).frame(width: 74, height: 74)
                Image(systemName: "viewfinder.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.indigo)
            }
        }
    }

    private func controlButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
                    .foregroundColor(.white)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }

    private var unavailableView: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.fill.badge.ellipsis")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("Scanner Unavailable")
                .font(.title2).bold()
            Text("DataScannerViewController requires a device with a camera running iOS 16+.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    private func bannerView(text: String, icon: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(color)
            Text(text).font(.subheadline).bold()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThickMaterial, in: Capsule())
        .shadow(radius: 8)
        .padding(.top, 8)
    }
}
