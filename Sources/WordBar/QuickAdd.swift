import AppKit
import Carbon.HIToolbox
import SwiftUI

final class GlobalHotKey {
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let action: () -> Void

    init?(keyCode: Int, modifiers: Int, action: @escaping () -> Void) {
        self.action = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let userData else { return noErr }
            Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue().action()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard installed == noErr else { return nil }
        let id = EventHotKeyID(signature: OSType(0x5742_4152), id: 1)
        guard RegisterEventHotKey(UInt32(keyCode), UInt32(modifiers), id, GetApplicationEventTarget(), 0, &ref) == noErr else {
            return nil
        }
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        if let handler { RemoveEventHandler(handler) }
    }
}

@MainActor
enum SelectionGrabber {
    static var trusted: Bool { AXIsProcessTrusted() }

    static func requestAccess() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    enum Grab {
        case text(String)
        case noAccess
        case nothing
    }

    static func grab() async -> Grab {
        guard trusted else { return .noAccess }
        if let t = selectedTextViaAX(), !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .text(t)
        }
        if let t = await copyViaKeystroke(), !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .text(t)
        }
        return .nothing
    }

    /// Native apps expose the selection directly, which leaves the clipboard untouched
    private static func selectedTextViaAX() -> String? {
        let system = AXUIElementCreateSystemWide()
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let focused, CFGetTypeID(focused) == AXUIElementGetTypeID() else { return nil }
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(focused as! AXUIElement, kAXSelectedTextAttribute as CFString, &value) == .success
        else { return nil }
        return value as? String
    }

    /// Browsers often don't expose web-page selection via AX, so press ⌘C and put the old clipboard back
    private static func copyViaKeystroke() async -> String? {
        // The user is still holding the hotkey modifiers; let go first so the app doesn't see ⌥⌘C (Inspect in Chrome)
        for _ in 0..<60 {
            let held = CGEventSource.flagsState(.combinedSessionState)
                .intersection([.maskCommand, .maskAlternate, .maskShift, .maskControl])
            if held.isEmpty { break }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }

        let pb = NSPasteboard.general
        let saved: [[NSPasteboard.PasteboardType: Data]] = (pb.pasteboardItems ?? []).map { item in
            item.types.reduce(into: [:]) { dict, type in dict[type] = item.data(forType: type) }
        }
        let count = pb.changeCount

        let src = CGEventSource(stateID: .hidSystemState)
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(kVK_ANSI_C), keyDown: down)
            e?.flags = .maskCommand
            e?.post(tap: .cghidEventTap)
        }

        for _ in 0..<50 where pb.changeCount == count {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        guard pb.changeCount != count else { return nil }
        let text = pb.string(forType: .string)

        if !saved.isEmpty {
            pb.clearContents()
            pb.writeObjects(saved.map { dict in
                let item = NSPasteboardItem()
                for (type, data) in dict { item.setData(data, forType: type) }
                return item
            })
        }
        return text
    }
}

final class QuickPanel: NSPanel {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
}

/// ⌥⌘E anywhere: copies the selected text and opens a small add-word panel next to the cursor.
/// The panel is non-activating, so the browser stays the active app and gets focus back on close.
@MainActor
final class QuickAddController: NSObject, NSWindowDelegate, ObservableObject {
    static let size = NSSize(width: 360, height: 300)
    static let defaultKeyCode = kVK_ANSI_E
    static let defaultModifiers = cmdKey | optionKey

    @Published private(set) var keyCode: Int
    @Published private(set) var modifiers: Int
    @Published private(set) var registered = false

    private let store: WordStore
    private var hotKey: GlobalHotKey?
    private var panel: QuickPanel?
    private var askedForAccess = false

    init(store: WordStore) {
        self.store = store
        let d = UserDefaults.standard
        keyCode = d.object(forKey: "hotkeyKeyCode") as? Int ?? Self.defaultKeyCode
        modifiers = d.object(forKey: "hotkeyModifiers") as? Int ?? Self.defaultModifiers
        super.init()
        resume()
    }

    var label: String { HotKeyFormat.label(keyCode: keyCode, modifiers: modifiers) }
    var isOpen: Bool { panel != nil }
    var isDefault: Bool { keyCode == Self.defaultKeyCode && modifiers == Self.defaultModifiers }

    private func register(_ keyCode: Int, _ modifiers: Int) -> GlobalHotKey? {
        GlobalHotKey(keyCode: keyCode, modifiers: modifiers) { [weak self] in
            MainActor.assumeIsolated { self?.toggle() }
        }
    }

    /// Frees the combination while the settings recorder listens for a new one
    func suspend() {
        hotKey = nil
    }

    func resume() {
        if hotKey == nil { hotKey = register(keyCode, modifiers) }
        registered = hotKey != nil
    }

    /// Returns false and keeps the old hotkey if the new one is taken
    func setHotKey(keyCode: Int, modifiers: Int) -> Bool {
        hotKey = nil
        guard let hk = register(keyCode, modifiers) else {
            resume()
            return false
        }
        hotKey = hk
        registered = true
        self.keyCode = keyCode
        self.modifiers = modifiers
        UserDefaults.standard.set(keyCode, forKey: "hotkeyKeyCode")
        UserDefaults.standard.set(modifiers, forKey: "hotkeyModifiers")
        return true
    }

    func toggle() {
        if panel != nil {
            close()
            return
        }
        let mouse = NSEvent.mouseLocation
        Task {
            var text = ""
            var note: QuickNote?
            switch await SelectionGrabber.grab() {
            case .text(let raw):
                text = raw.split(whereSeparator: \.isWhitespace).joined(separator: " ")
                if text.count > 200 { text = String(text.prefix(200)) }
            case .noAccess:
                note = .noAccess
                if !askedForAccess {
                    askedForAccess = true
                    SelectionGrabber.requestAccess()
                }
            case .nothing:
                note = .nothingSelected
            }
            show(text: text, note: note, at: mouse)
        }
    }

    private func show(text: String, note: QuickNote?, at mouse: NSPoint) {
        let size = Self.size
        let p = QuickPanel(contentRect: NSRect(origin: .zero, size: size),
                           styleMask: [.nonactivatingPanel, .borderless],
                           backing: .buffered, defer: false)
        p.level = .floating
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.hidesOnDeactivate = false
        p.isMovableByWindowBackground = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.onCancel = { [weak self] in self?.close() }
        p.delegate = self

        let fx = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        fx.material = .popover
        fx.blendingMode = .behindWindow
        fx.state = .active
        fx.wantsLayer = true
        fx.layer?.cornerRadius = 12
        fx.layer?.masksToBounds = true
        let host = NSHostingView(rootView: AddView(quick: true, initialText: text, note: note) { [weak self] in self?.close() }
            .environmentObject(store))
        host.frame = fx.bounds
        host.autoresizingMask = [.width, .height]
        fx.addSubview(host)
        p.contentView = fx

        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        var origin = NSPoint(x: mouse.x - 40, y: mouse.y - 18 - size.height)
        if let vf = screen?.visibleFrame {
            origin.x = min(max(origin.x, vf.minX), vf.maxX - size.width)
            origin.y = min(max(origin.y, vf.minY), vf.maxY - size.height)
        }
        p.setFrameOrigin(origin)
        panel = p
        p.makeKeyAndOrderFront(nil)
    }

    func close() {
        guard let p = panel else { return }
        panel = nil
        p.delegate = nil
        p.orderOut(nil)
    }

    nonisolated func windowDidResignKey(_ notification: Notification) {
        MainActor.assumeIsolated { close() }
    }
}

enum HotKeyFormat {
    private static let names: [Int: String] = [
        kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D", kVK_ANSI_E: "E", kVK_ANSI_F: "F",
        kVK_ANSI_G: "G", kVK_ANSI_H: "H", kVK_ANSI_I: "I", kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_L: "L",
        kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O", kVK_ANSI_P: "P", kVK_ANSI_Q: "Q", kVK_ANSI_R: "R",
        kVK_ANSI_S: "S", kVK_ANSI_T: "T", kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X",
        kVK_ANSI_Y: "Y", kVK_ANSI_Z: "Z",
        kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3", kVK_ANSI_4: "4",
        kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7", kVK_ANSI_8: "8", kVK_ANSI_9: "9",
        kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=", kVK_ANSI_LeftBracket: "[", kVK_ANSI_RightBracket: "]",
        kVK_ANSI_Backslash: "\\", kVK_ANSI_Semicolon: ";", kVK_ANSI_Quote: "'", kVK_ANSI_Comma: ",",
        kVK_ANSI_Period: ".", kVK_ANSI_Slash: "/", kVK_ANSI_Grave: "`",
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    static func keyName(_ keyCode: Int) -> String? { names[keyCode] }

    static func label(keyCode: Int, modifiers: Int) -> String {
        var s = ""
        if modifiers & controlKey != 0 { s += "⌃" }
        if modifiers & optionKey != 0 { s += "⌥" }
        if modifiers & shiftKey != 0 { s += "⇧" }
        if modifiers & cmdKey != 0 { s += "⌘" }
        return s + (names[keyCode] ?? "#\(keyCode)")
    }

    static func carbonModifiers(_ flags: NSEvent.ModifierFlags) -> Int {
        var m = 0
        if flags.contains(.command) { m |= cmdKey }
        if flags.contains(.option) { m |= optionKey }
        if flags.contains(.control) { m |= controlKey }
        if flags.contains(.shift) { m |= shiftKey }
        return m
    }
}

struct HotKeyRecorder: View {
    @ObservedObject var controller: QuickAddController
    @State private var recording = false
    @State private var monitor: Any?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Button(recording ? L("Натисни…") : controller.label) {
                    recording ? stop() : start()
                }
                .font(.system(size: 12, design: .monospaced))
                .frame(minWidth: 90)
                if !recording && !controller.isDefault {
                    Button {
                        _ = controller.setHotKey(keyCode: QuickAddController.defaultKeyCode,
                                                 modifiers: QuickAddController.defaultModifiers)
                        error = nil
                    } label: { Image(systemName: "arrow.uturn.backward") }
                    .buttonStyle(.borderless)
                    .help(L("Скинути на ⌥⌘E"))
                }
            }
            if let error {
                Text(error).font(.caption).foregroundStyle(.orange)
            } else if recording {
                Text(L("Натисни нову комбінацію з ⌘, ⌥ або ⌃. Esc — скасувати")).font(.caption).foregroundStyle(.secondary)
            } else if !controller.registered {
                Text(L("%@ вже зайняте іншою програмою", controller.label)).font(.caption).foregroundStyle(.orange)
            }
        }
        .onDisappear { stop() }
    }

    private func start() {
        error = nil
        recording = true
        controller.suspend()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording {
            recording = false
            controller.resume()
        }
    }

    private func handle(_ event: NSEvent) {
        let mods = HotKeyFormat.carbonModifiers(event.modifierFlags)
        let key = Int(event.keyCode)
        if key == kVK_Escape && mods == 0 { return stop() }
        guard HotKeyFormat.keyName(key) != nil else {
            error = L("Цю клавішу не можна використати")
            return
        }
        guard mods & (cmdKey | optionKey | controlKey) != 0 else {
            error = L("Додай ⌘, ⌥ або ⌃ — інакше клавіша заважатиме друкувати")
            return
        }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
        error = controller.setHotKey(keyCode: key, modifiers: mods)
            ? nil
            : L("%@ зайняте іншою програмою або системою", HotKeyFormat.label(keyCode: key, modifiers: mods))
    }
}

enum QuickNote {
    case noAccess, nothingSelected
}
