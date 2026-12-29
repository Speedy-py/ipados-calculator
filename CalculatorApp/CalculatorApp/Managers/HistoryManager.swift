import Foundation
import Combine

/// Persists calculation history as a small JSON file in Application Support.
/// Keeps memory footprint bounded (at most 250 entries) and requires no network or dependencies.
final class HistoryManager: ObservableObject {

    @Published private(set) var entries: [HistoryEntry] = []

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let fileURL: URL
    private let writeQueue = DispatchQueue(label: "calculator.history.write", qos: .utility)
    private let maxEntries = 250

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let folder = support.appendingPathComponent("Calculator", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            self.fileURL = folder.appendingPathComponent("history.json")
        }
        encoder.dateEncodingStrategy = .secondsSince1970
        decoder.dateDecodingStrategy = .secondsSince1970
        load()
    }

    func add(_ entry: HistoryEntry) {
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
        persist()
    }

    func delete(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        persist()
    }

    func delete(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        persist()
    }

    func clear() {
        entries.removeAll()
        persist()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let saved = try? decoder.decode([HistoryEntry].self, from: data) else {
            entries = []
            return
        }
        entries = Array(saved.prefix(maxEntries))
    }

    private func persist() {
        let snapshot = entries
        writeQueue.async { [weak self] in
            guard let self else { return }
            guard let data = try? self.encoder.encode(snapshot) else { return }
            try? data.write(to: self.fileURL, options: .atomic)
        }
    }
}
