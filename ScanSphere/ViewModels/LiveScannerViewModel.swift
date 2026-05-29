import Foundation
import VisionKit
import Combine

@MainActor
final class LiveScannerViewModel: ObservableObject {
    @Published var recognizedItems: [RecognizedItem] = []
    @Published var isScanning: Bool = false
    @Published var isScannerAvailable: Bool = false
    @Published var capturedTranscript: String = ""
    @Published var showCaptureConfirmation: Bool = false
    @Published var errorMessage: String?

    let scannerViewController: DataScannerViewController

    init() {
        scannerViewController = DataScannerViewController(
            recognizedDataTypes: [.text(languages: [], textContentType: nil)],
            qualityLevel: .balanced,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        isScannerAvailable = DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    func startScanning() {
        guard isScannerAvailable else {
            errorMessage = "Camera scanner is not available on this device."
            return
        }
        do {
            try scannerViewController.startScanning()
            isScanning = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopScanning() {
        scannerViewController.stopScanning()
        isScanning = false
    }

    func captureCurrentText() -> String {
        let lines = recognizedItems.compactMap { item -> String? in
            if case .text(let t) = item { return t.transcript }
            return nil
        }
        let result = lines.joined(separator: "\n")
        capturedTranscript = result
        showCaptureConfirmation = !result.isEmpty
        return result
    }

    func clearItems() {
        recognizedItems = []
    }

    var liveTextSummary: String {
        let texts = recognizedItems.compactMap { item -> String? in
            if case .text(let t) = item { return t.transcript }
            return nil
        }
        return texts.joined(separator: " ").prefix(200).description
    }
}
