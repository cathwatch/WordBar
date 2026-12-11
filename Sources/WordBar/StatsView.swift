import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: WordStore

    private var accuracy: String {
        let right = store.words.reduce(0) { $0 + $1.correct }
        let total = right + store.words.reduce(0) { $0 + $1.wrong }
        guard total > 0 else { return "—" }
        return String(format: "%.0f%%", Double(right) / Double(total) * 100)
    }

    private var addedThisWeek: Int {
        let weekAgo = Date().addingTimeInterval(-7 * 86_400)
        return store.words.filter { $0.added >= weekAgo }.count
    }

    private var hardest: [Word] {
        store.words.filter { $0.wrong > 0 }.sorted { $0.wrong - $0.correct > $1.wrong - $1.correct }.prefix(3).map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: "chart.bar.xaxis", title: L("Статистика"))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                stat(L("Всього слів"), "\(store.words.count)")
                stat(L("Вивчено"), "\(store.words.filter(\.isLearned).count)")
                stat(L("На повторення"), "\(store.dueCount)")
                stat(L("Точність"), accuracy)
                stat(L("За тиждень"), "+\(addedThisWeek)")
                stat(L("Відповідей"), "\(store.words.reduce(0) { $0 + $1.correct + $1.wrong })")
            }

            Text(L("Рівні засвоєння")).font(.caption).foregroundStyle(.secondary)
            boxesChart

            if !hardest.isEmpty {
                Text(L("Найважчі")).font(.caption).foregroundStyle(.secondary)
                ForEach(hardest) { w in
                    HStack {
                        Text(w.text).fontWeight(.medium)
                        Text("— \(w.translation)").foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                        Text("✗\(w.wrong)").foregroundStyle(.red)
                    }
                    .font(.system(size: 12))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 20, weight: .semibold)).monospacedDigit()
            Text(title).font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))
    }

    private var boxesChart: some View {
        let counts = (0..<WordStore.intervals.count).map { b in store.words.filter { $0.box == b }.count }
        let maxCount = max(counts.max() ?? 1, 1)
        return HStack(alignment: .bottom, spacing: 6) {
            ForEach(counts.indices, id: \.self) { i in
                VStack(spacing: 3) {
                    Text("\(counts[i])").font(.system(size: 10)).foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(i >= WordStore.learnedBox ? Color.green : Color.accentColor)
                        .frame(height: max(2, CGFloat(counts[i]) / CGFloat(maxCount) * 50))
                    Text("\(i)").font(.system(size: 10)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 80)
    }
}
