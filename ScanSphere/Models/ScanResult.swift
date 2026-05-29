import Foundation

struct ScanResult: Identifiable, Codable, Hashable {
    let id: UUID
    let timestamp: Date
    let type: ScanType
    let content: String
    let symbology: String?
    var isFavorite: Bool
    var category: UserCategory

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        type: ScanType,
        content: String,
        symbology: String? = nil,
        isFavorite: Bool = false,
        category: UserCategory = .uncategorized
    ) {
        self.id = id
        self.timestamp = timestamp
        self.type = type
        self.content = content
        self.symbology = symbology
        self.isFavorite = isFavorite
        self.category = category
    }

    var displayTitle: String {
        let truncated = content.prefix(60)
        return truncated.count < content.count ? "\(truncated)…" : String(truncated)
    }

    var wordCount: Int {
        content.split(separator: " ").count
    }

    enum ScanType: String, Codable, CaseIterable, Identifiable {
        case text = "Text"
        case barcode = "Barcode"
        case document = "Document"

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .text: return "text.viewfinder"
            case .barcode: return "barcode.viewfinder"
            case .document: return "doc.viewfinder"
            }
        }

        var accentColor: String {
            switch self {
            case .text: return "indigo"
            case .barcode: return "orange"
            case .document: return "teal"
            }
        }
    }

    enum UserCategory: String, Codable, CaseIterable, Identifiable {
        case uncategorized = "All"
        case url = "URL"
        case contact = "Contact"
        case product = "Product"
        case note = "Note"

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .uncategorized: return "square.grid.2x2"
            case .url: return "link"
            case .contact: return "person.crop.circle"
            case .product: return "shippingbox"
            case .note: return "note.text"
            }
        }
    }
}

extension ScanResult {
    static func fromBarcode(content: String, symbology: String) -> ScanResult {
        let category: UserCategory
        if content.hasPrefix("http") || content.hasPrefix("www") {
            category = .url
        } else if content.hasPrefix("MECARD") || content.hasPrefix("BEGIN:VCARD") {
            category = .contact
        } else {
            category = .product
        }
        return ScanResult(type: .barcode, content: content, symbology: symbology, category: category)
    }

    static func fromText(content: String) -> ScanResult {
        let category: UserCategory
        if content.hasPrefix("http") || content.hasPrefix("www") {
            category = .url
        } else {
            category = .note
        }
        return ScanResult(type: .text, content: content, category: category)
    }

    static func fromDocument(content: String) -> ScanResult {
        ScanResult(type: .document, content: content, category: .note)
    }
}
