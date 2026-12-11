import SwiftUI
import AppKit

struct AddView: View {
    @EnvironmentObject private var store: WordStore
    @AppStorage("foreignLang") private var foreignLang = "en"
    @AppStorage("nativeLang") private var nativeLang = "uk"

    @State private var input = ""
    @State private var result: TranslationResult?
    @State private var translation = ""
    @State private var loading = false
    @State private var error: String?
    @State private var savedText: String?
    @State private var pending: Task<Void, Never>?
    @FocusState private var focused: Bool

    private let quick: Bool
    private let note: QuickNote?
    private let onDone: (() -> Void)?

    init(quick: Bool = false, initialText: String = "", note: QuickNote? = nil, onDone: (() -> Void)? = nil) {
        self.quick = quick
        self.note = note
        self.onDone = onDone
        _input = State(initialValue: initialText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if quick {
                HStack {
                    Image(systemName: "character.book.closed.fill").foregroundStyle(Color.accentColor)
                    Text(L("Додати слово")).font(.headline)
                    Spacer()
                    Button { onDone?() } label: { Image(systemName: "xmark") }
                        .buttonStyle(.borderless)
                        .help(L("Закрити (Esc)"))
                }
            } else {
                SectionHeader(icon: "plus.circle", title: L("Нове слово"), subtitle: L("Слово або фраза — переклад підтягнеться сам"))
            }

            HStack(spacing: 6) {
                TextField(L("наприклад: serendipity"), text: $input)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.large)
                    .focused($focused)
                    .onSubmit(submit)
                Button(action: pasteFromClipboard) {
                    Image(systemName: "doc.on.clipboard")
                }
                .help(L("Вставити з буфера"))
                .controlSize(.large)
            }

            Divider()

            Group {
                if loading {
                    HStack { ProgressView().controlSize(.small); Text(L("Перекладаю…")).foregroundStyle(.secondary) }
                } else if let error {
                    Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                } else if let result {
                    resultCard(result)
                } else if let savedText {
                    Label(L("«%@» збережено", savedText), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else if quick {
                    VStack(alignment: .leading, spacing: 8) {
                        switch note {
                        case .noAccess:
                            Label(L("WordBar не має доступу Accessibility, тому не може взяти виділене слово."),
                                  systemImage: "lock.shield")
                                .font(.callout).foregroundStyle(.orange)
                            Text(L("Увімкни WordBar у Приватність → Accessibility. Якщо він там уже є — прибери «−» і додай знову: після перевстановлення старий дозвіл не діє."))
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Button(L("Відкрити налаштування Accessibility")) {
                                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                                onDone?()
                            }
                        case .nothingSelected:
                            Text(L("Не вдалося взяти виділене — введи слово вручну")).font(.caption).foregroundStyle(.secondary)
                        case nil:
                            EmptyView()
                        }
                        Text(L("Enter — зберегти, Esc — закрити")).font(.caption).foregroundStyle(.tertiary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)

            if !quick { recent }
        }
        .padding(14)
        .frame(width: quick ? QuickAddController.size.width : nil,
               height: quick ? QuickAddController.size.height : nil, alignment: .topLeading)
        .onAppear {
            focused = true
            if quick && !input.isEmpty {
                pending = Task { await translate() }
            }
        }
        .onChange(of: input) { _ in scheduleTranslate() }
        .onExitCommand(perform: quick ? { onDone?() } : nil)
    }

    @ViewBuilder
    private func resultCard(_ r: TranslationResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if quick {
                ScrollView { resultBody(r).padding(.trailing, 8) }
            } else {
                resultBody(r)
            }

            HStack {
                if store.contains(r.original) != nil {
                    Text(L("Вже є у словнику — оновиться")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(L("Зберегти"), action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(translation.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func resultBody(_ r: TranslationResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(r.original)
                    .font(.system(size: r.original.count > 40 ? 14 : 17, weight: .semibold))
                    .lineLimit(4)
                    .textSelection(.enabled)
                    .help(r.original)
                Button { Speaker.say(r.original, lang: r.sourceLang) } label: { Image(systemName: "speaker.wave.2") }
                    .buttonStyle(.borderless)
                Spacer()
                Text("\(r.sourceLang.uppercased()) → \(nativeLang.uppercased())")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize()
            }

            TextField(L("Переклад"), text: $translation, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...6)
                .onSubmit(save)

            if !r.alternatives.isEmpty {
                Text(L("Інші значення (клік — додати)")).font(.caption).foregroundStyle(.secondary)
                FlowLayout(spacing: 5) {
                    ForEach(r.alternatives, id: \.self) { alt in
                        Chip(text: alt) { appendAlternative(alt) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !store.words.isEmpty {
                Text(L("Останні")).font(.caption).foregroundStyle(.secondary)
                ForEach(store.words.prefix(3)) { w in
                    HStack {
                        Text(w.text).fontWeight(.medium).lineLimit(1)
                        Text("— \(w.translation)").foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                    }
                    .font(.system(size: 12))
                }
            }
        }
    }

    private func appendAlternative(_ alt: String) {
        let parts = translation.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard !parts.contains(where: { $0.normalizedKey == alt.normalizedKey }) else { return }
        translation = translation.isEmpty ? alt : translation + ", " + alt
    }

    private func pasteFromClipboard() {
        if let s = NSPasteboard.general.string(forType: .string) {
            input = s.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private func submit() {
        if let result, !loading, result.original.normalizedKey == input.normalizedKey || result.translation.normalizedKey == input.normalizedKey {
            save()
        } else {
            pending?.cancel()
            pending = Task { await translate() }
        }
    }

    private func scheduleTranslate() {
        pending?.cancel()
        error = nil
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            result = nil
            loading = false
            return
        }
        savedText = nil
        pending = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            await translate()
        }
    }

    private func translate() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        loading = true
        defer { if !Task.isCancelled { loading = false } }
        do {
            let r = try await Translator.translate(text, foreign: foreignLang, native: nativeLang)
            guard !Task.isCancelled else { return }
            result = r
            translation = r.translation
            error = nil
        } catch {
            guard !Task.isCancelled, (error as? URLError)?.code != .cancelled else { return }
            result = nil
            self.error = (error as? LocalizedError)?.errorDescription ?? L("Помилка мережі")
        }
    }

    private func save() {
        guard let r = result else { return }
        let t = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        let alts = r.alternatives.filter { !t.normalizedKey.contains($0.normalizedKey) }
        store.add(text: r.original, translation: t, alternatives: alts, sourceLang: r.sourceLang)
        pending?.cancel()
        savedText = r.original
        result = nil
        input = ""
        translation = ""
        focused = true
        if quick {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                if input.isEmpty { onDone?() }
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(width: bounds.width, subviews: subviews) {
            for (index, x, size) in row.items {
                subviews[index].place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + row.y),
                                      proposal: ProposedViewSize(size))
            }
        }
    }

    private struct Row { var items: [(Int, CGFloat, CGSize)] = []; var y: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        var x: CGFloat = 0
        for (i, sv) in subviews.enumerated() {
            let size = sv.sizeThatFits(ProposedViewSize(width: width.isFinite ? width : nil, height: nil))
            if x > 0 && x + size.width > width {
                let prev = rows[rows.count - 1]
                rows.append(Row(y: prev.y + prev.height + spacing))
                x = 0
            }
            rows[rows.count - 1].items.append((i, x, size))
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
            x += size.width + spacing
        }
        return rows
    }
}
