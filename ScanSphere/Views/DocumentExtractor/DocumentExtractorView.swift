import SwiftUI

struct DocumentExtractorView: View {
    @StateObject private var viewModel = DocumentExtractorViewModel()
    @ObservedObject var vaultViewModel: ScanVaultViewModel
    @State private var showShareSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                if let document = viewModel.extractedDocument {
                    extractedView(document)
                } else if viewModel.isScanning {
                    scanningView
                } else {
                    readyView
                }
            }
            .navigationTitle("Document Extractor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
        }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            if viewModel.isScanning {
                Button("Extract") { viewModel.stopAndExtract() }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
            } else if viewModel.extractedDocument != nil {
                Button("Rescan") { viewModel.clearDocument(); viewModel.startScanning() }
            } else {
                EmptyView()
            }
        }
    }

    private var readyView: some View {
        VStack(spacing: 32) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.teal.opacity(0.1))
                    .frame(width: 120, height: 120)
                Image(systemName: "doc.viewfinder.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(
                        LinearGradient(colors: [.teal, .cyan], startPoint: .top, endPoint: .bottom)
                    )
            }

            VStack(spacing: 8) {
                Text("Document Extractor")
                    .font(.title2).bold()
                Text("Point your camera at text to extract and analyze the full document content.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button {
                viewModel.startScanning()
            } label: {
                Label("Start Scanning", systemImage: "camera.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
            .padding(.horizontal, 40)
            Spacer()
        }
    }

    private var scanningView: some View {
        ZStack {
            DocumentScannerRepresentable(viewModel: viewModel)
                .ignoresSafeArea()

            VStack {
                liveStatsBar
                Spacer()
                extractButton
            }
        }
    }

    private var liveStatsBar: some View {
        HStack {
            Label("\(viewModel.recognizedItems.count) text blocks", systemImage: "text.alignleft")
                .font(.caption).bold()
                .foregroundColor(.white)
            Spacer()
            Text("Tap 'Extract' when ready")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var extractButton: some View {
        Button {
            viewModel.stopAndExtract()
        } label: {
            Label("Extract Document", systemImage: "doc.badge.plus")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
        .tint(.teal)
        .padding(.horizontal, 40)
        .padding(.bottom, 40)
    }

    @ViewBuilder
    private func extractedView(_ doc: DocumentExtractorViewModel.ExtractedDocument) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statsGrid(doc)
                keyPhrasesSection(doc)
                fullTextSection(doc)
                saveSection(doc)
            }
            .padding()
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [doc.fullText])
        }
    }

    private func statsGrid(_ doc: DocumentExtractorViewModel.ExtractedDocument) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCell(title: "\(doc.wordCount)", subtitle: "Words", icon: "textformat.abc")
            StatCell(title: "\(doc.lineCount)", subtitle: "Lines", icon: "text.justify")
            StatCell(title: doc.detectedLanguage.uppercased(), subtitle: "Language", icon: "globe")
            StatCell(title: "\(doc.characterCount)", subtitle: "Chars", icon: "character.cursor.ibeam")
            StatCell(title: doc.sentimentLabel, subtitle: "Sentiment", icon: doc.sentimentIcon)
            StatCell(title: "\(doc.keyPhrases.count)", subtitle: "Keywords", icon: "tag")
        }
    }

    private func keyPhrasesSection(_ doc: DocumentExtractorViewModel.ExtractedDocument) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Key Phrases")
                .font(.headline)
            FlowLayout(spacing: 6) {
                ForEach(doc.keyPhrases, id: \.self) { phrase in
                    Text(phrase)
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.teal.opacity(0.15), in: Capsule())
                        .foregroundColor(.teal)
                }
            }
        }
    }

    private func fullTextSection(_ doc: DocumentExtractorViewModel.ExtractedDocument) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Extracted Text")
                    .font(.headline)
                Spacer()
                Button {
                    UIPasteboard.general.string = doc.fullText
                } label: {
                    Label("Copy", systemImage: "doc.on.clipboard")
                        .font(.caption)
                }
                .tint(.teal)
            }

            Text(doc.fullText)
                .font(.body)
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func saveSection(_ doc: DocumentExtractorViewModel.ExtractedDocument) -> some View {
        HStack(spacing: 12) {
            Button {
                showShareSheet = true
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.teal)

            Button {
                let result = ScanResult.fromDocument(content: doc.fullText)
                vaultViewModel.save(result: result)
            } label: {
                Label("Save to Vault", systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
        }
    }
}

private struct StatCell: View {
    let title: String
    let subtitle: String
    let icon: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.teal)
            Text(title)
                .font(.headline).bold()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 { y += rowHeight + spacing; x = 0; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX { y += rowHeight + spacing; x = bounds.minX; rowHeight = 0 }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
