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
        Self.quickAdd = QuickAddController(store: .shared)
        Updater.shared.start()
    }
}
