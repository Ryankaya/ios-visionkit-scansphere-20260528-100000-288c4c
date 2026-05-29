import Foundation
import VisionKit
import NaturalLanguage

@MainActor
final class DocumentExtractorViewModel: ObservableObject {
    @Published var recognizedItems: [RecognizedItem] = []
    @Published var isScanning: Bool = false
    @Published var isScannerAvailable: Bool = false
    @Published var extractedDocument: ExtractedDocument?
    @Published var errorMessage: String?
    @Published var showExportSheet: Bool = false

    let scannerViewController: DataScannerViewController

    init() {
        scannerViewController = DataScannerViewController(
            recognizedDataTypes: [.text(languages: [], textContentType: nil)],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: false
        )
        isScannerAvailable = DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    func startScanning() {
        guard isScannerAvailable else {
            errorMessage = "Document scanner is not available on this device."
            return
        }
        extractedDocument = nil
        do {
            try scannerViewController.startScanning()
            isScanning = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopAndExtract() {
        scannerViewController.stopScanning()
        isScanning = false
        extractDocument()
    }

    private func extractDocument() {
        let lines = recognizedItems.compactMap { item -> String? in
            if case .text(let t) = item { return t.transcript }
            return nil
        }

        guard !lines.isEmpty else { return }

        let fullText = lines.joined(separator: "\n")
        let language = detectLanguage(fullText)
        let keyPhrases = extractKeyPhrases(from: fullText)
        let sentimentScore = analyzeSentiment(fullText)

        extractedDocument = ExtractedDocument(
            rawLines: lines,
            fullText: fullText,
            detectedLanguage: language,
            keyPhrases: keyPhrases,
            sentimentScore: sentimentScore
        )
    }

    private func detectLanguage(_ text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue ?? "unknown"
    }

    private func extractKeyPhrases(from text: String) -> [String] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = text
        var phrases: [String] = []
        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .omitOther]
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: options) { tag, range in
            if tag == .noun || tag == .verb {
                let word = String(text[range])
                if word.count > 3 { phrases.append(word) }
            }
            return true
        }
        let unique = Array(NSOrderedSet(array: phrases.prefix(20))).compactMap { $0 as? String }
        return Array(unique.prefix(10))
    }

    private func analyzeSentiment(_ text: String) -> Double {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text
        var scores: [Double] = []
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .sentence, scheme: .sentimentScore, options: []) { tag, _ in
            if let value = tag.flatMap({ Double($0.rawValue) }) {
                scores.append(value)
            }
            return true
        }
        guard !scores.isEmpty else { return 0 }
        return scores.reduce(0, +) / Double(scores.count)
    }

    func clearDocument() {
        extractedDocument = nil
        recognizedItems = []
    }

    struct ExtractedDocument {
        let rawLines: [String]
        let fullText: String
        let detectedLanguage: String
        let keyPhrases: [String]
        let sentimentScore: Double

        var wordCount: Int { fullText.split(separator: " ").count }
        var lineCount: Int { rawLines.count }
        var characterCount: Int { fullText.count }

        var sentimentLabel: String {
            switch sentimentScore {
            case 0.1...: return "Positive"
            case ..<(-0.1): return "Negative"
            default: return "Neutral"
            }
        }

        var sentimentIcon: String {
            switch sentimentScore {
            case 0.1...: return "face.smiling"
            case ..<(-0.1): return "face.dashed"
            default: return "minus.circle"
            }
        }
    }
}
