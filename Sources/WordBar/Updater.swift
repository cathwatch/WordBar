import AppKit
import CryptoKit
import Foundation

/// Checks GitHub Releases for a newer signed build, downloads it in the background
/// and swaps the .app once the user isn't using WordBar.
@MainActor
final class Updater: ObservableObject {
    static let shared = Updater()

    private static let manifestURL = URL(string: "https://github.com/cathwatch/WordBar/releases/latest/download/latest.json")!
    private static let publicKey = "8pFDgHPp+XOSAxd2MXcvDKD5jk/XJUvOehaNx3qVrwM="

    @Published private(set) var status = ""

    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    private var checking = false
    private var readyApp: URL?
    private var timer: Timer?

    private struct Asset: Decodable { let url: URL; let sha256: String; let signature: String }
    private struct Manifest: Decodable { let version: String; let mac: Asset? }

    func start() {
        if UserDefaults.standard.string(forKey: "lastRunVersion").map({ Self.newer(version, than: $0) }) == true {
            status = L("оновлено до %@", version)
        }
        UserDefaults.standard.set(version, forKey: "lastRunVersion")

        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.check() }
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
    }

    func check() {
        guard !checking, readyApp == nil else { return }
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            status = L("збірка для розробки — оновлення вимкнені")
            return
        }
        checking = true
        status = L("перевіряю оновлення…")
        Task {
            defer { checking = false }
            do {
                guard let (app, newVersion) = try await download() else {
                    status = L("остання версія")
                    return
                }
                readyApp = app
                status = L("завантажено %@ — встановиться, коли WordBar буде неактивний", newVersion)
                applyWhenIdle()
            } catch {
                status = L("не вдалося перевірити оновлення")
            }
        }
    }

    private func download() async throws -> (URL, String)? {
        var req = URLRequest(url: Self.manifestURL)
        req.setValue("WordBar/\(version)", forHTTPHeaderField: "User-Agent")
        req.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code == 404 { return nil }
        guard code == 200 else { throw URLError(.badServerResponse) }
        let m = try JSONDecoder().decode(Manifest.self, from: data)
        guard let asset = m.mac, Self.newer(m.version, than: version) else { return nil }

        let (tmp, dlResp) = try await URLSession.shared.download(from: asset.url)
        guard (dlResp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let zip = try Data(contentsOf: tmp, options: .mappedIfSafe)
        try Self.verify(zip, version: m.version, asset: asset)

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("WordBar-update-\(m.version)", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let zipURL = dir.appendingPathComponent("WordBar.zip")
        try zip.write(to: zipURL)
        try Self.run("/usr/bin/ditto", ["-x", "-k", zipURL.path, dir.path])
        let app = dir.appendingPathComponent("WordBar.app")
        guard Bundle(url: app)?.bundleIdentifier == Bundle.main.bundleIdentifier else {
            throw URLError(.cannotDecodeContentData)
        }
        return (app, m.version)
    }

    private static func verify(_ data: Data, version: String, asset: Asset) throws {
        let sum = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard sum == asset.sha256.lowercased(),
              let keyData = Data(base64Encoded: publicKey),
              let sig = Data(base64Encoded: asset.signature),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
              key.isValidSignature(sig, for: Data("wordbar:mac:\(version):\(sum)".utf8))
        else { throw URLError(.secureConnectionFailed) }
    }

    private func applyWhenIdle() {
        guard let app = readyApp else { return }
        // Don't yank the app away while the menu, the settings or the quick-add panel is in use
        if NSApp.isActive || AppDelegate.quickAdd?.isOpen == true {
            DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in self?.applyWhenIdle() }
            return
        }
        let target = Bundle.main.bundleURL.path
        let script = """
        while kill -0 \(ProcessInfo.processInfo.processIdentifier) 2>/dev/null; do sleep 0.2; done
        rm -rf "\(target)" && mv "\(app.path)" "\(target)"
        xattr -dr com.apple.quarantine "\(target)" 2>/dev/null
        open "\(target)"
        """
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", script]
        do {
            try p.run()
            NSApp.terminate(nil)
        } catch {
            readyApp = nil
            status = L("не вдалося встановити оновлення")
        }
    }

    private static func run(_ tool: String, _ args: [String]) throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        try p.run()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw URLError(.cannotDecodeContentData) }
    }

    nonisolated static func newer(_ a: String, than b: String) -> Bool {
        func parts(_ v: String) -> [Int] {
            v.trimmingCharacters(in: CharacterSet(charactersIn: "v ")).split(separator: ".").compactMap { Int($0) }
        }
        let pa = parts(a), pb = parts(b)
        for i in 0..<max(pa.count, pb.count) {
            let x = i < pa.count ? pa[i] : 0
            let y = i < pb.count ? pb[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}
