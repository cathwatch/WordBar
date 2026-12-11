import Foundation
import AVFoundation

struct TranslationResult: Equatable {
    var original: String
    var translation: String
    var alternatives: [String]
    var sourceLang: String
}

enum Translator {
    enum Failure: LocalizedError {
        case badResponse
        var errorDescription: String? { L("Не вдалося отримати переклад") }
    }

    private struct Response: Decodable {
        struct Sentence: Decodable { let trans: String? }
        struct Dict: Decodable { let pos: String?; let terms: [String]? }
        let sentences: [Sentence]?
        let dict: [Dict]?
        let src: String?
    }

    private static let endpoints = [
        ("https://translate.googleapis.com/translate_a/single", "gtx"),
        ("https://clients5.google.com/translate_a/single", "dict-chrome-ex"),
    ]
    nonisolated(unsafe) private static var preferred = 0

    // Google rate-limits each unofficial endpoint per IP separately (HTTP 429), so fall back to the other one
    private static func request(_ text: String, from: String, to: String) async throws -> Response {
        var lastError: Error = Failure.badResponse
        let start = preferred
        for i in 0..<endpoints.count {
            let idx = (start + i) % endpoints.count
            do {
                let r = try await request(text, from: from, to: to, endpoint: endpoints[idx])
                preferred = idx
                return r
            } catch let e as URLError where e.code == .cancelled {
                throw e
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    // Unofficial Google Translate endpoints used by browser extensions: no API key needed
    private static func request(_ text: String, from: String, to: String, endpoint: (String, String)) async throws -> Response {
        var c = URLComponents(string: endpoint.0)!
        c.queryItems = [
            URLQueryItem(name: "client", value: endpoint.1),
            URLQueryItem(name: "sl", value: from),
            URLQueryItem(name: "tl", value: to),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "dt", value: "bd"),
            URLQueryItem(name: "dj", value: "1"),
            URLQueryItem(name: "q", value: text),
        ]
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 10
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.badResponse }
        return try JSONDecoder().decode(Response.self, from: data)
    }

    private static func joined(_ r: Response) -> String {
        (r.sentences ?? []).compactMap(\.trans).joined().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func alternatives(_ r: Response, excluding main: String) -> [String] {
        var seen = Set([main.normalizedKey])
        var out: [String] = []
        for d in r.dict ?? [] {
            for t in d.terms ?? [] where seen.insert(t.normalizedKey).inserted {
                out.append(t)
            }
        }
        return Array(out.prefix(8))
    }

    private struct MemoryResponse: Decodable {
        struct Data: Decodable { let translatedText: String; let match: Double? }
        let responseData: Data
        let responseStatus: Int?
    }

    // MyMemory handles idioms much better than the free Google endpoint, which translates phrases literally
    private static func memory(_ text: String, from: String, to: String) async -> (String, Double)? {
        var c = URLComponents(string: "https://api.mymemory.translated.net/get")!
        c.queryItems = [URLQueryItem(name: "q", value: text), URLQueryItem(name: "langpair", value: "\(from)|\(to)")]
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 8
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let r = try? JSONDecoder().decode(MemoryResponse.self, from: data),
              r.responseStatus ?? 200 == 200 else { return nil }
        let t = r.responseData.translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !t.uppercased().contains("MYMEMORY WARNING") else { return nil }
        return (t, r.responseData.match ?? 0)
    }

    private static func isPhrase(_ s: String) -> Bool {
        s.split(whereSeparator: \.isWhitespace).count > 1
    }

    /// Picks the primary translation between Google and MyMemory; the other one becomes an alternative.
    private static func merge(google: String, memory: (String, Double)?, phrase: Bool, extra: [String]) -> (String, [String]) {
        var primary = google
        var others = extra
        if let (m, score) = memory, m.normalizedKey != google.normalizedKey {
            if phrase && score >= 0.7 {
                primary = m
                others.insert(google, at: 0)
            } else if score >= 0.5 {
                others.insert(m, at: 0)
            }
        }
        if primary.isEmpty { primary = others.first ?? "" }
        var seen: Set<String> = [primary.normalizedKey]
        return (primary, others.filter { seen.insert($0.normalizedKey).inserted })
    }

    /// Translates foreign → native. If the input is already in the native language,
    /// translates it to the foreign one and swaps, so the card is always foreign → native.
    static func translate(_ text: String, foreign: String, native: String) async throws -> TranslationResult {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var r = try await request(input, from: "auto", to: native)
        var detected = r.src ?? foreign

        if detected != foreign && detected != native {
            // Short words are often misdetected (e.g. Ukrainian "весело" as Russian), so fall back to the alphabet
            let cyrillic: Set<String> = ["uk", "ru", "be", "bg", "sr", "mk"]
            let hasCyrillic = input.unicodeScalars.contains { (0x0400...0x04FF).contains($0.value) }
            if cyrillic.contains(native) != cyrillic.contains(foreign) {
                detected = hasCyrillic == cyrillic.contains(native) ? native : foreign
            } else {
                detected = foreign
            }
            if detected == foreign {
                r = try await request(input, from: foreign, to: native)
            }
        }

        if detected == native {
            async let mem = memory(input, from: native, to: foreign)
            let back = try await request(input, from: native, to: foreign)
            let (foreignText, _) = merge(google: joined(back), memory: await mem, phrase: isPhrase(input), extra: [])
            guard !foreignText.isEmpty else { throw Failure.badResponse }
            return TranslationResult(original: foreignText, translation: input, alternatives: [], sourceLang: foreign)
        }

        let google = joined(r)
        let mem = await memory(input, from: detected, to: native)
        let (main, alts) = merge(google: google, memory: mem, phrase: isPhrase(input), extra: alternatives(r, excluding: google))
        guard !main.isEmpty else { throw Failure.badResponse }
        return TranslationResult(original: input, translation: main, alternatives: Array(alts.prefix(8)), sourceLang: detected)
    }
}

@MainActor
enum Speaker {
    private static let synth = AVSpeechSynthesizer()

    static func say(_ text: String, lang: String) {
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: lang == "en" ? "en-US" : lang)
        u.rate = 0.45
        synth.speak(u)
    }
}

enum AnswerChecker {
    static func normalize(_ s: String) -> String {
        var t = s.lowercased()
            .replacingOccurrences(of: "ʼ", with: "")
            .replacingOccurrences(of: "’", with: "")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "ё", with: "е")
        t = t.components(separatedBy: CharacterSet.punctuationCharacters.subtracting(CharacterSet(charactersIn: "-"))).joined()
        t = t.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        for prefix in ["to ", "a ", "an ", "the "] where t.hasPrefix(prefix) {
            t.removeFirst(prefix.count)
        }
        return t
    }

    static func variants(of s: String) -> [String] {
        s.components(separatedBy: CharacterSet(charactersIn: ",;/"))
            .map(normalize)
            .filter { !$0.isEmpty }
    }

    static func isCorrect(_ answer: String, expected: [String]) -> Bool {
        let a = normalize(answer)
        guard !a.isEmpty else { return false }
        let candidates = expected.flatMap(variants) + expected.map(normalize)
        return candidates.contains { c in
            if a == c { return true }
            let allowed = c.count >= 10 ? 2 : (c.count >= 5 ? 1 : 0)
            return allowed > 0 && levenshtein(a, c) <= allowed
        }
    }

    static func levenshtein(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        var cur = prev
        for i in 1...a.count {
            cur[0] = i
            for j in 1...b.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            swap(&prev, &cur)
        }
        return prev[b.count]
    }
}
