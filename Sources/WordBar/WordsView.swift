import SwiftUI

struct WordsView: View {
    @EnvironmentObject private var store: WordStore
    @State private var search = ""
    @State private var editing: UUID?
    @State private var editText = ""

    private var filtered: [Word] {
        let q = search.normalizedKey
        guard !q.isEmpty else { return store.words }
        return store.words.filter {
            $0.text.lowercased().contains(q) || $0.translation.lowercased().contains(q)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(icon: "list.bullet.rectangle", title: L("Словник: %@", "\(store.words.count)"),
                          subtitle: L("Вивчено %@", "\(store.words.filter(\.isLearned).count)"))

            TextField(L("Пошук"), text: $search)
                .textFieldStyle(.roundedBorder)

            if filtered.isEmpty {
                Spacer()
                Text(store.words.isEmpty ? L("Поки порожньо — додай перше слово") : L("Нічого не знайдено"))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filtered) { w in
                            row(w)
                            Divider().opacity(0.5)
                        }
                    }
                }
            }
        }
        .padding(14)
    }

    @ViewBuilder
    private func row(_ w: Word) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(w.text).font(.system(size: 13, weight: .semibold)).lineLimit(2)
                if editing == w.id {
                    TextField(L("Переклад"), text: $editText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { commitEdit(w) }
                } else {
                    Text(w.translation).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            Spacer(minLength: 4)
            BoxDots(box: w.box)
            Menu {
                Button(L("Озвучити")) { Speaker.say(w.text, lang: w.sourceLang) }
                Button(L("Редагувати переклад")) { editing = w.id; editText = w.translation }
                Button(L("Скинути прогрес")) { store.resetProgress(w.id) }
                Divider()
                Button(L("Видалити"), role: .destructive) { store.delete(w.id) }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { Speaker.say(w.text, lang: w.sourceLang) }
    }

    private func commitEdit(_ w: Word) {
        var updated = w
        let t = editText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { updated.translation = t; store.update(updated) }
        editing = nil
    }
}
