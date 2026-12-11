import Foundation

enum AppLanguage {
    static let key = "appLang"
    static let all: [(code: String, name: String)] = [("uk", "Українська"), ("en", "English")]

    static var systemDefault: String {
        Locale.preferredLanguages.first?.hasPrefix("uk") == true ? "uk" : "en"
    }

    static var current: String {
        UserDefaults.standard.string(forKey: key) ?? systemDefault
    }
}

let studyLanguages = ["en", "uk", "pl", "de", "fr", "es", "it"]

func languageName(_ code: String) -> String {
    let uk = ["en": "Англійська", "uk": "Українська", "pl": "Польська", "de": "Німецька",
              "fr": "Французька", "es": "Іспанська", "it": "Італійська"]
    return L(uk[code] ?? code)
}

/// "англійською" / "in English" — for phrases like "Як буде …"
func languageIn(_ code: String) -> String {
    let uk = ["en": "англійською", "uk": "українською", "pl": "польською", "de": "німецькою",
              "fr": "французькою", "es": "іспанською", "it": "італійською"]
    return L(uk[code] ?? code)
}

/// Ukrainian text is the key; `%@` placeholders are filled from `args` in order.
func L(_ key: String, _ args: String...) -> String {
    var s = AppLanguage.current == "uk" ? key : (english[key] ?? key)
    for a in args {
        guard let r = s.range(of: "%@") else { break }
        s.replaceSubrange(r, with: a)
    }
    return s
}

private let english: [String: String] = [
    "Англійська": "English", "Українська": "Ukrainian", "Польська": "Polish", "Німецька": "German",
    "Французька": "French", "Іспанська": "Spanish", "Італійська": "Italian",
    "англійською": "in English", "українською": "in Ukrainian", "польською": "in Polish", "німецькою": "in German",
    "французькою": "in French", "іспанською": "in Spanish", "італійською": "in Italian",

    "Додати слово": "Add word",
    "Закрити (Esc)": "Close (Esc)",
    "Нове слово": "New word",
    "Слово або фраза — переклад підтягнеться сам": "A word or phrase — the translation appears automatically",
    "наприклад: serendipity": "e.g. serendipity",
    "Вставити з буфера": "Paste from clipboard",
    "Перекладаю…": "Translating…",
    "«%@» збережено": "“%@” saved",
    "WordBar не має доступу Accessibility, тому не може взяти виділене слово.":
        "WordBar has no Accessibility access, so it can't grab the selected word.",
    "Увімкни WordBar у Приватність → Accessibility. Якщо він там уже є — прибери «−» і додай знову: після перевстановлення старий дозвіл не діє.":
        "Turn on WordBar in Privacy → Accessibility. If it's already there, remove it with “−” and add it again: after reinstalling, the old permission no longer works.",
    "Відкрити налаштування Accessibility": "Open Accessibility settings",
    "Не вдалося взяти виділене — введи слово вручну": "Couldn't grab the selection — type the word yourself",
    "Enter — зберегти, Esc — закрити": "Enter — save, Esc — close",
    "Вже є у словнику — оновиться": "Already in your dictionary — it will be updated",
    "Зберегти": "Save",
    "Переклад": "Translation",
    "Інші значення (клік — додати)": "Other meanings (click to add)",
    "Останні": "Recent",
    "Помилка мережі": "Network error",
    "Не вдалося отримати переклад": "Couldn't get a translation",

    "Додати": "Add",
    "Слова": "Words",
    "Тест": "Quiz",
    "Статистика": "Stats",
    "Налаштування": "Settings",
    "Вийти": "Quit",
    "Рівень засвоєння: %@": "Learning level: %@",

    "оновлено до %@": "updated to %@",
    "збірка для розробки — оновлення вимкнені": "development build — updates are off",
    "перевіряю оновлення…": "checking for updates…",
    "остання версія": "up to date",
    "доступна версія %@": "version %@ is available",
    "Доступна нова версія %@": "New version %@ is available",
    "Оновити": "Update",
    "Встановити %@": "Install %@",
    "не вдалося перевірити оновлення": "couldn't check for updates",
    "не вдалося встановити оновлення": "couldn't install the update",

    "Натисни…": "Press keys…",
    "Скинути на ⌥⌘E": "Reset to ⌥⌘E",
    "Натисни нову комбінацію з ⌘, ⌥ або ⌃. Esc — скасувати": "Press a new shortcut with ⌘, ⌥ or ⌃. Esc — cancel",
    "%@ вже зайняте іншою програмою": "%@ is already used by another app",
    "Цю клавішу не можна використати": "This key can't be used",
    "Додай ⌘, ⌥ або ⌃ — інакше клавіша заважатиме друкувати": "Add ⌘, ⌥ or ⌃ — otherwise the key would get in the way of typing",
    "%@ зайняте іншою програмою або системою": "%@ is used by another app or the system",

    "Мова програми": "App language",
    "Вивчаю": "I'm learning",
    "Перекладати на": "Translate into",
    "Напрям тесту": "Quiz direction",
    "Слово → переклад": "Word → translation",
    "Переклад → слово": "Translation → word",
    "Змішано": "Mixed",
    "Запускати автоматично": "Launch at login",
    "Швидке додавання": "Quick add",
    "Виділи слово будь-де і натисни цю комбінацію": "Select a word anywhere and press this shortcut",
    "Дозволити копіювання виділеного…": "Allow copying the selection…",
    "Без доступу Accessibility панель відкриється з порожнім полем.": "Without Accessibility access the panel opens with an empty field.",
    "Папка з даними": "Data folder",
    "words.json — можна бекапити чи перенести": "words.json — back it up or move it to another computer",
    "Перевірити оновлення": "Check for updates",
    "Не вдалось: %@. Запусти апку з /Applications.": "Failed: %@. Run the app from /Applications.",

    "Всього слів": "Total words",
    "Вивчено": "Learned",
    "На повторення": "To review",
    "Точність": "Accuracy",
    "За тиждень": "This week",
    "Відповідей": "Answers",
    "Рівні засвоєння": "Learning levels",
    "Найважчі": "Hardest",

    "Вільне тренування": "Free practice",
    "На повторення: %@": "To review: %@",
    "Легко": "Easy",
    "Середньо": "Medium",
    "Важко": "Hard",
    "Легко — вибір з трьох, Середньо — картки, Важко — ввести відповідь":
        "Easy — pick one of three, Medium — flashcards, Hard — type the answer",
    "Напрям: що показувати і що відповідати": "Direction: what is shown and what you answer",
    "Сесія: %@ з %@": "Session: %@ of %@",
    "Спочатку додай кілька слів": "Add a few words first",
    "Все повторено на сьогодні 🎉": "All done for today 🎉",
    "Потренуватись ще": "Keep practicing",
    "Що означає": "What does it mean",
    "Як буде %@": "How do you say it %@",
    "Не знав": "Didn't know",
    "Знав": "Knew it",
    "← / → на клавіатурі": "← / → on the keyboard",
    "Показати переклад": "Show translation",
    "пробіл — показати": "space — show",
    "Далі": "Next",
    "1 / 2 / 3 на клавіатурі": "1 / 2 / 3 on the keyboard",
    "Твоя відповідь": "Your answer",
    "Правильно!": "Correct!",
    "Не зовсім": "Not quite",
    "Не знаю": "Don't know",
    "Перевірити": "Check",

    "Словник: %@": "Dictionary: %@",
    "Вивчено %@": "Learned %@",
    "Пошук": "Search",
    "Поки порожньо — додай перше слово": "Nothing here yet — add your first word",
    "Нічого не знайдено": "Nothing found",
    "Озвучити": "Speak",
    "Редагувати переклад": "Edit translation",
    "Скинути прогрес": "Reset progress",
    "Видалити": "Delete",
]
