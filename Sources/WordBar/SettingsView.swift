import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject private var store: WordStore
    @AppStorage("foreignLang") private var foreignLang = "en"
    @AppStorage("nativeLang") private var nativeLang = "uk"
    @AppStorage("quizDirection") private var direction = "toNative"
    @AppStorage(AppLanguage.key) private var appLang = AppLanguage.systemDefault
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?
    @State private var accessibilityGranted = true
    @ObservedObject private var updater = Updater.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(icon: "gearshape", title: L("Налаштування"))

            Form {
                Picker(L("Мова програми"), selection: $appLang) {
                    ForEach(AppLanguage.all, id: \.code) { Text($0.name).tag($0.code) }
                }
                Picker(L("Вивчаю"), selection: $foreignLang) {
                    ForEach(studyLanguages, id: \.self) { Text(languageName($0)).tag($0) }
                }
                Picker(L("Перекладати на"), selection: $nativeLang) {
                    ForEach(studyLanguages, id: \.self) { Text(languageName($0)).tag($0) }
                }
                Picker(L("Напрям тесту"), selection: $direction) {
                    Text(L("Слово → переклад")).tag("toNative")
                    Text(L("Переклад → слово")).tag("toForeign")
                    Text(L("Змішано")).tag("mixed")
                }
                Toggle(L("Запускати автоматично"), isOn: $launchAtLogin)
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
                        Text(L("Швидке додавання"))
                        Spacer()
                        HotKeyRecorder(controller: quickAdd)
                    }
                    Text(L("Виділи слово будь-де і натисни цю комбінацію"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if !accessibilityGranted {
                    Button(L("Дозволити копіювання виділеного…")) {
                        SelectionGrabber.requestAccess()
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                    }
                    Text(L("Без доступу Accessibility панель відкриється з порожнім полем."))
                        .font(.caption2).foregroundStyle(.tertiary)
                }
            }
            .onAppear { accessibilityGranted = SelectionGrabber.trusted }

            Divider()

            HStack {
                Button(L("Папка з даними")) {
                    NSWorkspace.shared.open(store.dataDirectory)
                }
                Text(L("words.json — можна бекапити чи перенести"))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            HStack {
                Text("WordBar \(updater.version)" + (updater.status.isEmpty ? "" : " · \(updater.status)"))
                    .lineLimit(2)
                Spacer()
                if let v = updater.available {
                    Button(L("Встановити %@", v)) { updater.install() }
                        .controlSize(.small)
                        .buttonStyle(.borderedProminent)
                } else {
                    Button(L("Перевірити оновлення")) { updater.check() }
                        .controlSize(.small)
                }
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
            loginError = L("Не вдалось: %@. Запусти апку з /Applications.", error.localizedDescription)
        }
    }
}
