import Foundation
import Combine

@MainActor
final class ScanVaultViewModel: ObservableObject {
    @Published var results: [ScanResult] = []
    @Published var searchQuery: String = ""
    @Published var selectedType: ScanResult.ScanType? = nil
    @Published var selectedCategory: ScanResult.UserCategory? = nil
    @Published var showFavoritesOnly: Bool = false

    private let storageKey = "ScanSphere.vault"

    init() {
        load()
    }

    var filteredResults: [ScanResult] {
        results.filter { result in
            let matchesSearch = searchQuery.isEmpty
                || result.content.localizedCaseInsensitiveContains(searchQuery)
            let matchesType = selectedType == nil || result.type == selectedType
            let matchesCategory = selectedCategory == nil || result.category == selectedCategory
            let matchesFavorite = !showFavoritesOnly || result.isFavorite
            return matchesSearch && matchesType && matchesCategory && matchesFavorite
        }
    }

    var stats: VaultStats {
        let total = results.count
        let favorites = results.filter(\.isFavorite).count
        let byType = Dictionary(grouping: results, by: \.type)
            .mapValues(\.count)
        return VaultStats(total: total, favorites: favorites, byType: byType)
    }

    func save(result: ScanResult) {
        results.insert(result, at: 0)
        persist()
    }

    func delete(at offsets: IndexSet) {
        let idsToDelete = offsets.map { filteredResults[$0].id }
        results.removeAll { idsToDelete.contains($0.id) }
        persist()
    }

    func toggleFavorite(for result: ScanResult) {
        guard let idx = results.firstIndex(where: { $0.id == result.id }) else { return }
        results[idx].isFavorite.toggle()
        persist()
    }

    func updateCategory(_ category: ScanResult.UserCategory, for result: ScanResult) {
        guard let idx = results.firstIndex(where: { $0.id == result.id }) else { return }
        results[idx].category = category
        persist()
    }

    func clearAll() {
        results.removeAll()
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(results) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard
            let data = UserDefaults.standard.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode([ScanResult].self, from: data)
        else { return }
        results = decoded
    }

    struct VaultStats {
        let total: Int
        let favorites: Int
        let byType: [ScanResult.ScanType: Int]

        func count(for type: ScanResult.ScanType) -> Int {
            byType[type] ?? 0
        }
    }
}
