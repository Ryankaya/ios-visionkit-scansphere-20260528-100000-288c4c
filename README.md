# ScanSphere

A production-grade iOS app showcasing **VisionKit's DataScannerViewController** — Apple's high-level real-time scanning framework introduced in iOS 16.

## Features

### Live Text Scanner (`DataScannerViewController` + `.text`)
- Real-time text recognition across multiple items simultaneously
- Live animated bounding-box overlays via `isHighlightingEnabled: true`
- Pinch-to-zoom (`isPinchToZoomEnabled`)
- Guidance overlay (`isGuidanceEnabled`)
- One-tap capture of all recognized text to clipboard or Vault

### Code Scanner (`DataScannerViewController` + `.barCode`)
- Scans QR, EAN-13, Code-128, PDF417, Aztec, Data Matrix, EAN-8, UPC-E
- Payload type detection: URL, Wi-Fi, vCard/MECARD, email, phone, product
- Direct URL opening via `UIApplication.canOpenURL`
- Save decoded codes to vault with category tagging

### Document Extractor (multi-item text mode)
- Captures all text blocks in a scene then stops
- NaturalLanguage analysis: language detection (`NLLanguageRecognizer`), key-phrase extraction (`NLTagger .lexicalClass`), sentiment scoring (`NLTagger .sentimentScore`)
- Word / line / character stats
- Full text share via `UIActivityViewController`

### Scan Vault
- Persists all saves to `UserDefaults` as JSON
- Filter by scan type (Text / Barcode / Document)
- Favorites, category tagging, full-text search
- Stats overview grid
- Detail sheet with `ShareLink` and clipboard copy

## Architecture

Strict MVVM with `@MainActor` view models and no business logic in views.

```
ScanSphere/
├── Models/          # ScanResult (Codable), OverlayItem
├── ViewModels/      # LiveScannerVM, CodeScannerVM, DocumentExtractorVM, ScanVaultVM
├── Views/
│   ├── LiveScanner/    DataScannerRepresentable + LiveScannerView
│   ├── CodeScanner/    CodeScannerView + ScannedCodeSheet
│   ├── DocumentExtractor/ DocumentExtractorView
│   └── ScanVault/      ScanVaultView + ResultCard + DetailSheet
└── App/             ScanSphereApp + ContentView
```

## Apple Documentation

- [DataScannerViewController](https://developer.apple.com/documentation/visionkit/datascannerviewcontroller)
- [RecognizedItem](https://developer.apple.com/documentation/visionkit/recognizeditem)
- [DataScannerViewControllerDelegate](https://developer.apple.com/documentation/visionkit/datascannerviewcontrollerdelegate)
- [VisionKit overview](https://developer.apple.com/documentation/visionkit)
- [NLTagger](https://developer.apple.com/documentation/naturallanguage/nltagger)
- [NLLanguageRecognizer](https://developer.apple.com/documentation/naturallanguage/nllanguagerecognizer)

## Requirements

- iOS 16.2+
- Physical device with camera (DataScannerViewController is unavailable on Simulator)
- Camera permission granted at runtime
