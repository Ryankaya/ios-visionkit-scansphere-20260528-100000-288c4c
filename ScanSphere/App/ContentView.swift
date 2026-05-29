import SwiftUI

struct ContentView: View {
    @StateObject private var vaultViewModel = ScanVaultViewModel()

    var body: some View {
        TabView {
            LiveScannerView(vaultViewModel: vaultViewModel)
                .tabItem {
                    Label("Live Text", systemImage: "text.viewfinder")
                }

            CodeScannerView(vaultViewModel: vaultViewModel)
                .tabItem {
                    Label("Codes", systemImage: "barcode.viewfinder")
                }

            DocumentExtractorView(vaultViewModel: vaultViewModel)
                .tabItem {
                    Label("Documents", systemImage: "doc.viewfinder")
                }

            ScanVaultView(viewModel: vaultViewModel)
                .tabItem {
                    Label("Vault", systemImage: "tray.full")
                }
        }
        .tint(.indigo)
    }
}
