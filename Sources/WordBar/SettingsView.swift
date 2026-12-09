import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject private var store: WordStore
    @AppStorage("foreignLang") private var foreignLang = "en"
    @AppStorage("nativeLang") private var nativeLang = "uk"
    @AppStorage("quizDirection") private var direction = "toNative"
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?
    @State private var accessibilityGranted = true
    @ObservedObject private var updater = Updater.shared

    private let languages: [(String, String)] = [
        ("en", "Англійська"), ("uk", "Українська"), ("pl", "Польська"), ("de", "Німецька"),
        ("fr", "Французька"), ("es", "Іспанська"), ("it", "Італійська"), ("ru", "Російська"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(icon: "gearshape", title: "Налаштування")

            Form {
                Picker("Вивчаю", selection: $foreignLang) {
                    ForEach(languages, id: \.0) { Text($0.1).tag($0.0) }
                }
                Picker("Перекладати на", selection: $nativeLang) {
                    ForEach(languages, id: \.0) { Text($0.1).tag($0.0) }
                }
                Picker("Напрям тесту", selection: $direction) {
                    Text("Слово → переклад").tag("toNative")
                    Text("Переклад → слово").tag("toForeign")
                    Text("Змішано").tag("mixed")
                }
                Toggle("Запускати при вході в систему", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { setLaunchAtLogin($0) }
                if let loginError {
                    Text(loginError).font(.caption).foregroundStyle(.orange)
                }
            }
            .formStyle(.columns)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                if let quickAdd = AppDelegate.quickAdd {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Швидке додавання")
                        Spacer()
                        HotKeyRecorder(controller: quickAdd)
                    }
                    Text("Виділи слово будь-де і натисни цю комбінацію")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if !accessibilityGranted {
                    Button("Дозволити копіювання виділеного…") {
                        SelectionGrabber.requestAccess()
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                    }
                    Text("Без доступу Accessibility панель відкриється з порожнім полем.")
                        .font(.caption2).foregroundStyle(.tertiary)
                }
            }
            .onAppear { accessibilityGranted = SelectionGrabber.trusted }

            Divider()

            HStack {
                Button("Папка з даними") {
                    NSWorkspace.shared.open(store.dataDirectory)
                }
                Text("words.json — можна бекапити чи перенести")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            HStack {
                Text("WordBar \(updater.version)" + (updater.status.isEmpty ? "" : " · \(updater.status)"))
                    .lineLimit(2)
                Spacer()
                Button("Перевірити оновлення") { updater.check() }
                    .controlSize(.small)
            }
            .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(14)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = "Не вдалось: \(error.localizedDescription). Запусти апку з /Applications."
        }
    }
}
