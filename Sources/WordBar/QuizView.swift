import SwiftUI

struct QuizView: View {
    @EnvironmentObject private var store: WordStore
    @AppStorage("quizMode") private var mode = "cards"
    @AppStorage("quizDirection") private var direction = "toNative"
    @AppStorage("nativeLang") private var nativeLang = "uk"
    @AppStorage("foreignLang") private var foreignLang = "en"

    @State private var current: Word?
    @State private var askForeign = true
    @State private var revealed = false
    @State private var answer = ""
    @State private var verdict: Bool?
    @State private var options: [String] = []
    @State private var picked: Int?
    @State private var practice = false
    @State private var sessionRight = 0
    @State private var sessionTotal = 0
    @FocusState private var answerFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: "brain.head.profile", title: "Тест",
                          subtitle: practice ? "Вільне тренування" : "На повторення: \(store.dueCount)")

            HStack(spacing: 8) {
                Picker("", selection: $mode) {
                    Text("Легко").tag("choice")
                    Text("Середньо").tag("cards")
                    Text("Важко").tag("type")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .help("Легко — вибір з трьох, Середньо — картки, Важко — ввести відповідь")

                Picker("", selection: $direction) {
                    Text("\(foreignLang.uppercased()) → \(nativeLang.uppercased())").tag("toNative")
                    Text("\(nativeLang.uppercased()) → \(foreignLang.uppercased())").tag("toForeign")
                    Text("Змішано").tag("mixed")
                }
                .labelsHidden()
                .fixedSize()
                .help("Напрям: що показувати і що відповідати")
            }
            .onChange(of: mode) { _ in next(keepWord: true) }
            .onChange(of: direction) { _ in next(keepWord: true) }

            if let w = current {
                card(w)
            } else {
                emptyState
            }

            Spacer(minLength: 0)

            if sessionTotal > 0 {
                HStack {
                    Text("Сесія: \(sessionRight) з \(sessionTotal)")
                    Spacer()
                    ProgressView(value: Double(sessionRight), total: Double(sessionTotal))
                        .frame(width: 120)
                        .tint(.green)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .onAppear { if current == nil { next() } }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: store.words.isEmpty ? "tray" : "checkmark.seal.fill")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(store.words.isEmpty ? Color.secondary : Color.green)
            Text(store.words.isEmpty ? "Спочатку додай кілька слів" : "Все повторено на сьогодні 🎉")
                .font(.system(size: 14, weight: .medium))
            if !store.words.isEmpty {
                Button("Потренуватись ще") {
                    practice = true
                    next()
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 250)
    }

    @ViewBuilder
    private func card(_ w: Word) -> some View {
        let prompt = askForeign ? w.text : w.translation
        let expected = askForeign ? w.translation : w.text

        VStack(spacing: 14) {
            VStack(spacing: 6) {
                Text(askForeign ? "Що означає" : "Як буде \(langName(foreignLang))")
                    .font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    Text(prompt)
                        .font(.system(size: 22, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                    if askForeign {
                        Button { Speaker.say(w.text, lang: w.sourceLang) } label: { Image(systemName: "speaker.wave.2") }
                            .buttonStyle(.borderless)
                    }
                }
                BoxDots(box: w.box)
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.05)))

            switch mode {
            case "choice" where options.count >= 2:
                choiceControls(w)
            case "type":
                typeControls(w, expected: expected)
            default:
                cardsControls(w, expected: expected)
            }
        }
    }

    @ViewBuilder
    private func cardsControls(_ w: Word, expected: String) -> some View {
        if revealed {
            VStack(spacing: 4) {
                Text(expected).font(.system(size: 17, weight: .medium)).multilineTextAlignment(.center)
                if askForeign && !w.alternatives.isEmpty {
                    Text(w.alternatives.prefix(4).joined(separator: ", "))
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            HStack(spacing: 10) {
                Button { grade(w, correct: false) } label: {
                    Label("Не знав", systemImage: "xmark").frame(maxWidth: .infinity)
                }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .tint(.red)
                Button { grade(w, correct: true) } label: {
                    Label("Знав", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .tint(.green)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Text("← / → на клавіатурі").font(.caption2).foregroundStyle(.tertiary)
        } else {
            Button { revealed = true } label: {
                Text("Показати переклад").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .keyboardShortcut(.space, modifiers: [])
            Text("пробіл — показати").font(.caption2).foregroundStyle(.tertiary)
        }
    }

    @ViewBuilder
    private func choiceControls(_ w: Word) -> some View {
        let correctAnswer = askForeign ? w.translation : w.text
        VStack(spacing: 8) {
            ForEach(options.indices, id: \.self) { i in
                let isCorrect = options[i] == correctAnswer
                let color: Color? = picked == nil ? nil : (isCorrect ? .green : (picked == i ? .red : nil))
                Button { pick(i, w: w, correctAnswer: correctAnswer) } label: {
                    HStack {
                        Text("\(i + 1)").font(.system(size: 11, weight: .bold)).foregroundStyle(.secondary).frame(width: 14)
                        Text(options[i]).font(.system(size: 14, weight: .medium)).multilineTextAlignment(.leading).lineLimit(2)
                        Spacer()
                        if let color {
                            Image(systemName: color == .green ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(color)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 10).fill((color ?? .primary).opacity(color == nil ? 0.05 : 0.2)))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder((color ?? .primary).opacity(color == nil ? 0.15 : 0.6)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(picked != nil)
                .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: [])
            }
            if picked != nil {
                Button { next() } label: { Text("Далі").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            } else {
                Text("1 / 2 / 3 на клавіатурі").font(.caption2).foregroundStyle(.tertiary)
            }
        }
    }

    private func pick(_ i: Int, w: Word, correctAnswer: String) {
        guard picked == nil else { return }
        picked = i
        let ok = options[i] == correctAnswer
        store.record(w.id, correct: ok)
        sessionTotal += 1
        if ok {
            sessionRight += 1
            let id = w.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                if current?.id == id, picked != nil { next() }
            }
        }
    }

    private func makeOptions(for w: Word) -> [String] {
        let value: (Word) -> String = { askForeign ? $0.translation : $0.text }
        let correct = value(w)
        var seen: Set<String> = [correct.normalizedKey]
        var distractors: [String] = []
        for other in store.words.shuffled() where other.id != w.id {
            let v = value(other)
            if seen.insert(v.normalizedKey).inserted { distractors.append(v) }
            if distractors.count == 2 { break }
        }
        return (distractors + [correct]).shuffled()
    }

    private func langName(_ code: String) -> String {
        ["en": "англійською", "uk": "українською", "pl": "польською", "de": "німецькою",
         "fr": "французькою", "es": "іспанською", "it": "італійською", "ru": "російською"][code] ?? code
    }

    @ViewBuilder
    private func typeControls(_ w: Word, expected: String) -> some View {
        TextField("Твоя відповідь", text: $answer)
            .textFieldStyle(.roundedBorder)
            .controlSize(.large)
            .focused($answerFocused)
            .disabled(verdict != nil)
            .onSubmit { check(w) }
            .onAppear { answerFocused = true }

        if let verdict {
            VStack(spacing: 4) {
                Label(verdict ? "Правильно!" : "Не зовсім", systemImage: verdict ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(verdict ? .green : .red)
                    .font(.system(size: 14, weight: .semibold))
                Text(expected).font(.system(size: 15)).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            Button { next() } label: { Text("Далі").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        } else {
            HStack {
                Button("Не знаю") {
                    verdict = false
                    store.record(w.id, correct: false)
                    sessionTotal += 1
                }
                Spacer()
                Button("Перевірити") { check(w) }
                    .buttonStyle(.borderedProminent)
                    .disabled(answer.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func check(_ w: Word) {
        if verdict != nil { next(); return }
        guard !answer.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let expected = askForeign ? [w.translation] + w.alternatives : [w.text]
        let ok = AnswerChecker.isCorrect(answer, expected: expected)
        verdict = ok
        store.record(w.id, correct: ok)
        sessionTotal += 1
        if ok { sessionRight += 1 }
    }

    private func grade(_ w: Word, correct: Bool) {
        store.record(w.id, correct: correct)
        sessionTotal += 1
        if correct { sessionRight += 1 }
        next()
    }

    private func resetCard() {
        revealed = false
        answer = ""
        verdict = nil
        picked = nil
    }

    private func next(keepWord: Bool = false) {
        resetCard()
        if keepWord, let w = current {
            current = store.words.first { $0.id == w.id }
        } else if !practice && store.dueCount == 0 {
            current = nil
            return
        } else {
            current = store.nextQuizWord(excluding: current?.id, practice: practice)
        }
        switch direction {
        case "toForeign": askForeign = false
        case "mixed": askForeign = Bool.random()
        default: askForeign = true
        }
        if let w = current { options = makeOptions(for: w) }
        if mode == "type" { answerFocused = true }
    }
}
