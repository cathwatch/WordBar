import SwiftUI

@main
struct WordBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var store = WordStore.shared

    var body: some Scene {
        MenuBarExtra {
            RootView()
                .environmentObject(store)
        } label: {
            let due = store.dueCount
            Image(systemName: "character.book.closed.fill")
            if due > 0 {
                Text("\(due)")
            }
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor static var quickAdd: QuickAddController?

    @MainActor
    func applicationDidFinishLaunching(_ notification: Notification) {
        for key in ["foreignLang", "nativeLang"] where UserDefaults.standard.string(forKey: key).map({ !studyLanguages.contains($0) }) == true {
            UserDefaults.standard.removeObject(forKey: key)
        }
        Self.quickAdd = QuickAddController(store: .shared)
        #if DEBUG
        if let dir = ProcessInfo.processInfo.environment["WORDBAR_SNAPSHOT_DIR"] {
            Snapshot.run(to: URL(fileURLWithPath: dir, isDirectory: true))
            return
        }
        #endif
        Updater.shared.start()
    }
}
