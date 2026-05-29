import Foundation
import VisionKit

struct OverlayItem: Identifiable {
    let id: UUID
    let recognizedItem: RecognizedItem
    var isSelected: Bool = false

    init(recognizedItem: RecognizedItem) {
        self.id = recognizedItem.id
        self.recognizedItem = recognizedItem
    }

    var transcript: String {
        switch recognizedItem {
        case .text(let text): return text.transcript
        case .barCode(let barcode): return barcode.payloadStringValue ?? "—"
        @unknown default: return ""
        }
    }

    var symbologyName: String? {
        guard case .barCode(let barcode) = recognizedItem else { return nil }
        return barcode.observation.symbology.rawValue
    }
}
