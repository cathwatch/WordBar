#if DEBUG
import SwiftUI
import AppKit

/// Renders the app's screens to PNG for the README: `WORDBAR_SNAPSHOT_DIR=… WORDBAR_DATA_DIR=… .build/debug/WordBar`.
/// The app draws its own windows, so no Screen Recording permission is needed.
@MainActor
enum Snapshot {
    private static var windows: [NSWindow] = []

    static func run(to dir: URL) {
        Task {
            for lang in ["uk", "en"] {
                UserDefaults.standard.set(lang, forKey: AppLanguage.key)
                UserDefaults.standard.set("cards", forKey: "quizMode")
                let out = lang == "uk" ? dir : dir.appendingPathComponent(lang, isDirectory: true)
                try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
                let tabs: [(String, Tab)] = [("add", .add), ("words", .words), ("quiz", .quiz), ("stats", .stats), ("settings", .settings)]
                for (name, tab) in tabs {
                    await render(RootView(tab: tab), wait: 1, to: out.appendingPathComponent("\(name).png"))
                }
                if ProcessInfo.processInfo.environment["WORDBAR_SNAPSHOT_UPDATE"] != nil {
                    Updater.shared.simulateAvailable("1.0.4")
                    await render(RootView(tab: .settings), wait: 1, to: out.appendingPathComponent("update.png"))
                    Updater.shared.simulateAvailable(nil)
                }
                await render(AddView(quick: true, initialText: "breathtaking")
                    .frame(width: QuickAddController.size.width, height: QuickAddController.size.height),
                             wait: 4, to: out.appendingPathComponent("quick-add.png"))
            }
            NSApp.terminate(nil)
        }
    }

    private static func render(_ view: some View, wait: Double, to url: URL) async {
        let framed = view
            .environmentObject(WordStore.shared)
            .background(Color(nsColor: NSColor(white: 0.16, alpha: 1)))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(1)
        let host = NSHostingView(rootView: framed)
        host.frame.size = host.fittingSize
        let w = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: host.frame.size),
                         styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.appearance = NSAppearance(named: .darkAqua)
        w.contentView = host
        w.orderFrontRegardless()
        windows.append(w)
        try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
        host.frame.size = host.fittingSize
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        w.orderOut(nil)
    }
}
#endif
