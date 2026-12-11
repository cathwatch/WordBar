import Foundation

struct Word: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var translation: String
    var alternatives: [String] = []
    var sourceLang = "en"
    var added = Date()
    var box = 0
    var nextReview = Date()
    var correct = 0
    var wrong = 0

    var isLearned: Bool { box >= WordStore.learnedBox }
}

@MainActor
final class WordStore: ObservableObject {
    static let shared = WordStore()
    nonisolated static let learnedBox = 4
    // Leitner intervals in days, indexed by box
    nonisolated static let intervals: [Double] = [0, 1, 3, 7, 14, 30, 60]

    @Published private(set) var words: [Word] = []
    @Published private var tick = Date()

    let dataDirectory: URL
    private let fileURL: URL
    private var timer: Timer?

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dataDirectory = ProcessInfo.processInfo.environment["WORDBAR_DATA_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? base.appendingPathComponent("WordBar", isDirectory: true)
        try? FileManager.default.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        fileURL = dataDirectory.appendingPathComponent("words.json")
        load()
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick = Date() }
        }
    }

    var dueWords: [Word] {
        let now = max(tick, Date())
        return words.filter { $0.nextReview <= now }
    }

    var dueCount: Int { dueWords.count }

    func contains(_ text: String) -> Word? {
        let key = text.normalizedKey
        return words.first { $0.text.normalizedKey == key }
    }

    @discardableResult
    func add(text: String, translation: String, alternatives: [String], sourceLang: String) -> Word {
        if var existing = contains(text) {
            existing.translation = translation
            existing.alternatives = alternatives
            update(existing)
            return existing
        }
        let word = Word(text: text, translation: translation, alternatives: alternatives, sourceLang: sourceLang)
        words.insert(word, at: 0)
        save()
        return word
    }

    func update(_ word: Word) {
        guard let i = words.firstIndex(where: { $0.id == word.id }) else { return }
        words[i] = word
        save()
    }

    func delete(_ id: UUID) {
        words.removeAll { $0.id == id }
        save()
    }

    func resetProgress(_ id: UUID) {
        guard var w = words.first(where: { $0.id == id }) else { return }
        w.box = 0
        w.nextReview = Date()
        update(w)
    }

    func record(_ id: UUID, correct: Bool) {
        guard var w = words.first(where: { $0.id == id }) else { return }
        if correct {
            w.correct += 1
            w.box = min(w.box + 1, Self.intervals.count - 1)
            w.nextReview = Date().addingTimeInterval(Self.intervals[w.box] * 86_400)
        } else {
            w.wrong += 1
            w.box = 0
            w.nextReview = Date().addingTimeInterval(10 * 60)
        }
        update(w)
    }

    func nextQuizWord(excluding: UUID?, practice: Bool) -> Word? {
        let pool = practice ? words : dueWords
        let candidates = pool.filter { $0.id != excluding }
        if candidates.isEmpty { return pool.first }
        if practice {
            let minBox = candidates.map(\.box).min() ?? 0
            let weak = candidates.filter { $0.box <= minBox + 1 }
            return weak.randomElement()
        }
        return candidates.randomElement()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        words = (try? decoder.decode([Word].self, from: data)) ?? []
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(words) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

extension String {
    var normalizedKey: String {
        trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
