import SwiftUI

enum Tab {
    case add, words, quiz, stats, settings
}

struct RootView: View {
    @EnvironmentObject private var store: WordStore
    @State private var tab: Tab

    init(tab: Tab = .add) {
        _tab = State(initialValue: tab)
    }
    @AppStorage(AppLanguage.key) private var appLang = AppLanguage.systemDefault
    @ObservedObject private var updater = Updater.shared

    var body: some View {
        VStack(spacing: 8) {
            if let v = updater.available {
                HStack {
                    Image(systemName: "arrow.down.circle.fill").foregroundStyle(Color.accentColor)
                    Text(L("Доступна нова версія %@", v)).font(.callout)
                    Spacer()
                    Button(L("Оновити")) { updater.install() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .panelBackground()
            }
            content
        }
        .padding(10)
        .id(appLang)
    }

    private var content: some View {
        HStack(alignment: .top, spacing: 10) {
            Group {
                switch tab {
                case .add: AddView()
                case .words: WordsView()
                case .quiz: QuizView()
                case .stats: StatsView()
                case .settings: SettingsView()
                }
            }
            .frame(width: 340, height: 444, alignment: .topLeading)
            .panelBackground()

            VStack(spacing: 8) {
                TileButton(icon: "plus.circle", title: L("Додати"), selected: tab == .add) { tab = .add }
                TileButton(icon: "list.bullet.rectangle", title: L("Слова"), selected: tab == .words) { tab = .words }
                TileButton(icon: "brain.head.profile", title: L("Тест"), selected: tab == .quiz, badge: store.dueCount) { tab = .quiz }
                TileButton(icon: "chart.bar.xaxis", title: L("Статистика"), selected: tab == .stats) { tab = .stats }
                TileButton(icon: "gearshape", title: L("Налаштування"), selected: tab == .settings) { tab = .settings }
                TileButton(icon: "power", title: L("Вийти")) { NSApp.terminate(nil) }
            }
        }
    }
}

struct TileButton: View {
    let icon: String
    let title: String
    var selected = false
    var badge = 0
    let action: () -> Void

    @State private var hover = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .regular))
                    .frame(height: 24)
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(width: 92, height: 68)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? Color.accentColor.opacity(0.35) : Color.primary.opacity(hover ? 0.12 : 0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(selected ? 0.3 : 0.15), lineWidth: 1)
            )
            .overlay(alignment: .topTrailing) {
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.red))
                        .padding(5)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

struct SectionHeader: View {
    let icon: String
    let title: String
    var subtitle: String?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .light))
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 18, weight: .semibold))
                if let subtitle {
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct Chip: View {
    let text: String
    var action: (() -> Void)?

    var body: some View {
        let label = Text(text)
            .font(.system(size: 11.5))
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.primary.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.primary.opacity(0.12)))
        if let action {
            Button(action: action) { label }.buttonStyle(.plain)
        } else {
            label
        }
    }
}

struct BoxDots: View {
    let box: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<WordStore.intervals.count - 1, id: \.self) { i in
                Circle()
                    .fill(i < box ? Color.accentColor : Color.primary.opacity(0.15))
                    .frame(width: 5, height: 5)
            }
        }
        .help(L("Рівень засвоєння: %@", "\(box)"))
    }
}

extension View {
    func panelBackground() -> some View {
        background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
        )
    }
}
