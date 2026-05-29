import SwiftUI

struct ScanVaultView: View {
    @ObservedObject var viewModel: ScanVaultViewModel
    @State private var showClearAlert = false
    @State private var selectedResult: ScanResult?

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.results.isEmpty {
                    emptyState
                } else {
                    vaultContent
                }
            }
            .navigationTitle("Scan Vault")
            .searchable(text: $viewModel.searchQuery, prompt: "Search scans…")
            .toolbar { toolbarContent }
            .alert("Clear All Scans?", isPresented: $showClearAlert) {
                Button("Clear All", role: .destructive) { viewModel.clearAll() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete all \(viewModel.results.count) saved scans.")
            }
            .sheet(item: $selectedResult) { result in
                ResultDetailSheet(result: result, viewModel: viewModel)
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Toggle(isOn: $viewModel.showFavoritesOnly) {
                    Label("Favorites Only", systemImage: "star.fill")
                }
                Divider()
                ForEach(ScanResult.ScanType.allCases) { type in
                    Button {
                        viewModel.selectedType = viewModel.selectedType == type ? nil : type
                    } label: {
                        if viewModel.selectedType == type {
                            Label(type.rawValue, systemImage: "checkmark")
                        } else {
                            Label(type.rawValue, systemImage: type.systemImage)
                        }
                    }
                }
                Divider()
                Button(role: .destructive) { showClearAlert = true } label: {
                    Label("Clear All", systemImage: "trash")
                }
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No Scans Yet")
                .font(.title2).bold()
            Text("Scanned text, barcodes, and documents will appear here.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    private var vaultContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                statsOverview
                typeFilterChips
                resultsList
            }
            .padding()
        }
    }

    private var statsOverview: some View {
        let stats = viewModel.stats
        return HStack(spacing: 12) {
            VaultStatCell(value: "\(stats.total)", label: "Total", color: .indigo)
            VaultStatCell(value: "\(stats.favorites)", label: "Saved", color: .yellow)
            VaultStatCell(value: "\(stats.count(for: .barcode))", label: "Codes", color: .orange)
            VaultStatCell(value: "\(stats.count(for: .document))", label: "Docs", color: .teal)
        }
    }

    private var typeFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(label: "All", icon: "square.grid.2x2", isSelected: viewModel.selectedType == nil) {
                    viewModel.selectedType = nil
                }
                ForEach(ScanResult.ScanType.allCases) { type in
                    FilterChip(
                        label: type.rawValue,
                        icon: type.systemImage,
                        isSelected: viewModel.selectedType == type
                    ) {
                        viewModel.selectedType = viewModel.selectedType == type ? nil : type
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private var resultsList: some View {
        LazyVStack(spacing: 10) {
            if viewModel.filteredResults.isEmpty {
                Text("No results match your filters.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.top, 40)
            } else {
                ForEach(viewModel.filteredResults) { result in
                    ResultCard(result: result, viewModel: viewModel)
                        .onTapGesture { selectedResult = result }
                }
                .onDelete { viewModel.delete(at: $0) }
            }
        }
    }
}

private struct VaultStatCell: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3).bold()
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct FilterChip: View {
    let label: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.caption)
                Text(label).font(.caption).bold()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? Color.indigo : Color(.secondarySystemBackground),
                        in: Capsule())
            .foregroundColor(isSelected ? .white : .primary)
        }
    }
}

struct ResultCard: View {
    let result: ScanResult
    @ObservedObject var viewModel: ScanVaultViewModel

    private var typeColor: Color {
        switch result.type {
        case .text: return .indigo
        case .barcode: return .orange
        case .document: return .teal
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(typeColor.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: result.type.systemImage)
                    .font(.system(size: 18))
                    .foregroundColor(typeColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(result.displayTitle)
                    .font(.subheadline).bold()
                    .lineLimit(2)
                HStack(spacing: 6) {
                    if let sym = result.symbology {
                        Text(sym).font(.caption2).foregroundColor(.secondary)
                        Text("·").font(.caption2).foregroundColor(.secondary)
                    }
                    Text(result.timestamp.formatted(.relative(presentation: .named)))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text("·").font(.caption2).foregroundColor(.secondary)
                    Text(result.category.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button {
                viewModel.toggleFavorite(for: result)
            } label: {
                Image(systemName: result.isFavorite ? "star.fill" : "star")
                    .foregroundColor(result.isFavorite ? .yellow : .secondary)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct ResultDetailSheet: View {
    let result: ScanResult
    @ObservedObject var viewModel: ScanVaultViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: ScanResult.UserCategory

    init(result: ScanResult, viewModel: ScanVaultViewModel) {
        self.result = result
        self.viewModel = viewModel
        _selectedCategory = State(initialValue: result.category)
    }

    private var typeColor: Color {
        switch result.type {
        case .text: return .indigo
        case .barcode: return .orange
        case .document: return .teal
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerView
                    metadataSection
                    contentSection
                    categorySection
                    actionsSection
                }
                .padding()
            }
            .navigationTitle("Scan Detail")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        viewModel.toggleFavorite(for: result)
                    } label: {
                        Image(systemName: result.isFavorite ? "star.fill" : "star")
                            .foregroundColor(result.isFavorite ? .yellow : .secondary)
                    }
                }
            }
        }
    }

    private var headerView: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(typeColor.opacity(0.15))
                    .frame(width: 56, height: 56)
                Image(systemName: result.type.systemImage)
                    .font(.system(size: 24))
                    .foregroundColor(typeColor)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(result.type.rawValue)
                    .font(.headline).bold()
                    .foregroundColor(typeColor)
                Text(result.timestamp.formatted(date: .long, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var metadataSection: some View {
        HStack(spacing: 16) {
            metaBadge(icon: "text.word.spacing", value: "\(result.wordCount) words")
            if let sym = result.symbology {
                metaBadge(icon: "barcode", value: sym)
            }
        }
    }

    private func metaBadge(icon: String, value: String) -> some View {
        Label(value, systemImage: icon)
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(.secondarySystemBackground), in: Capsule())
    }

    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Content")
                .font(.subheadline).bold()
                .foregroundColor(.secondary)
            Text(result.content)
                .font(.body)
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Category")
                .font(.subheadline).bold()
                .foregroundColor(.secondary)
            Picker("Category", selection: $selectedCategory) {
                ForEach(ScanResult.UserCategory.allCases) { cat in
                    Label(cat.rawValue, systemImage: cat.systemImage).tag(cat)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedCategory) { _, newValue in
                viewModel.updateCategory(newValue, for: result)
            }
        }
    }

    private var actionsSection: some View {
        HStack(spacing: 12) {
            Button {
                UIPasteboard.general.string = result.content
            } label: {
                Label("Copy", systemImage: "doc.on.clipboard")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(typeColor)

            ShareLink(item: result.content) {
                Label("Share", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(typeColor)
        }
    }
}
