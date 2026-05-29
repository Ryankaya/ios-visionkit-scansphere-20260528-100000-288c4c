import Foundation
import VisionKit
import Vision

@MainActor
final class CodeScannerViewModel: ObservableObject {
    @Published var recognizedItems: [RecognizedItem] = []
    @Published var isScanning: Bool = false
    @Published var isScannerAvailable: Bool = false
    @Published var lastScannedCode: ScannedCode?
    @Published var errorMessage: String?
    @Published var selectedSymbologies: Set<VNBarcodeSymbology> = [
        .qr, .ean13, .code128, .pdf417, .aztec, .dataMatrix, .ean8, .upce
    ]

    let scannerViewController: DataScannerViewController

    init() {
        let recognizedTypes: Set<DataScannerViewController.RecognizedDataType> = [
            .barCode(symbologies: [.qr, .ean13, .code128, .pdf417, .aztec, .dataMatrix, .ean8, .upce])
        ]
        scannerViewController = DataScannerViewController(
            recognizedDataTypes: recognizedTypes,
            qualityLevel: .accurate,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        isScannerAvailable = DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    func startScanning() {
        guard isScannerAvailable else {
            errorMessage = "Barcode scanner is not available on this device."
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

    func handleNewItems(_ items: [RecognizedItem]) {
        recognizedItems = items
        if let first = items.first, case .barCode(let barcode) = first {
            let payload = barcode.payloadStringValue ?? ""
            let symbology = barcode.observation.symbology.rawValue
            lastScannedCode = ScannedCode(
                payload: payload,
                symbology: symbology,
                codeType: CodeType(from: payload)
            )
            scannerViewController.stopScanning()
            isScanning = false
        }
    }

    func dismissAndRescan() {
        lastScannedCode = nil
        startScanning()
    }

    struct ScannedCode {
        let payload: String
        let symbology: String
        let codeType: CodeType

        var displayTitle: String {
            switch codeType {
            case .url: return "URL"
            case .wifi: return "Wi-Fi Network"
            case .contact: return "Contact Card"
            case .email: return "Email Address"
            case .phone: return "Phone Number"
            case .product: return "Product Code"
            case .text: return "Text"
            }
        }

        var icon: String {
            switch codeType {
            case .url: return "globe"
            case .wifi: return "wifi"
            case .contact: return "person.crop.circle"
            case .email: return "envelope"
            case .phone: return "phone"
            case .product: return "shippingbox"
            case .text: return "text.quote"
            }
        }
    }

    enum CodeType {
        case url, wifi, contact, email, phone, product, text

        init(from payload: String) {
            if payload.hasPrefix("http://") || payload.hasPrefix("https://") || payload.hasPrefix("www.") {
                self = .url
            } else if payload.hasPrefix("WIFI:") {
                self = .wifi
            } else if payload.hasPrefix("BEGIN:VCARD") || payload.hasPrefix("MECARD:") {
                self = .contact
            } else if payload.hasPrefix("mailto:") {
                self = .email
            } else if payload.hasPrefix("tel:") {
                self = .phone
            } else if payload.allSatisfy({ $0.isNumber }) && payload.count >= 8 {
                self = .product
            } else {
                self = .text
            }
        }
    }
}
