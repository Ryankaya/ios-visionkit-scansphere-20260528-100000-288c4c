import SwiftUI
import VisionKit

struct DataScannerRepresentable: UIViewControllerRepresentable {
    @ObservedObject var viewModel: LiveScannerViewModel

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = viewModel.scannerViewController
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let viewModel: LiveScannerViewModel

        init(viewModel: LiveScannerViewModel) {
            self.viewModel = viewModel
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            Task { @MainActor in
                viewModel.isScanning = false
                viewModel.errorMessage = error.localizedDescription
            }
        }
    }
}

struct CodeScannerRepresentable: UIViewControllerRepresentable {
    @ObservedObject var viewModel: CodeScannerViewModel

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = viewModel.scannerViewController
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let viewModel: CodeScannerViewModel

        init(viewModel: CodeScannerViewModel) {
            self.viewModel = viewModel
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.handleNewItems(allItems) }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.handleNewItems(allItems) }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            Task { @MainActor in
                viewModel.isScanning = false
                viewModel.errorMessage = error.localizedDescription
            }
        }
    }
}

struct DocumentScannerRepresentable: UIViewControllerRepresentable {
    @ObservedObject var viewModel: DocumentExtractorViewModel

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = viewModel.scannerViewController
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let viewModel: DocumentExtractorViewModel

        init(viewModel: DocumentExtractorViewModel) {
            self.viewModel = viewModel
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            Task { @MainActor in viewModel.recognizedItems = allItems }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            Task { @MainActor in
                viewModel.isScanning = false
                viewModel.errorMessage = error.localizedDescription
            }
        }
    }
}
