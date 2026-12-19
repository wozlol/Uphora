import AppKit
import JavaScriptCore

/// GitHub View code coloring: the bundled highlight.js finds the parts of a code block, and they get GitHub's colors.
/// A language highlight.js does not know stays one color.
final class CodeColors {
    static let shared = CodeColors()
    private let ctx = JSContext()!
    private var cache: [String: [(NSRange, String)]] = [:]

    private init() {
        ctx.evaluateScript(Res.text("highlight.min.js"))
        // Reads the highlighted HTML back into ranges of the plain code with their class names.
        ctx.evaluateScript("""
        function __tokens(code, lang) {
          if (!lang || !hljs.getLanguage(lang)) return [];
          var html;
          try { html = hljs.highlight(code, { language: lang, ignoreIllegals: true }).value; } catch (e) { return []; }
          var out = [], stack = [], pos = 0, i = 0;
          while (i < html.length) {
            var ch = html[i];
            if (ch === '<') {
              var j = html.indexOf('>', i), tag = html.substring(i + 1, j);
              if (tag[0] === '/') { var s = stack.pop(); if (s && s.cls) out.push([s.start, pos - s.start, s.cls]); }
              else { var m = tag.match(/class="([^"]*)"/); stack.push({ start: pos, cls: m ? m[1] : '' }); }
              i = j + 1;
            } else if (ch === '&') { pos += 1; i = html.indexOf(';', i) + 1; }
            else { pos += 1; i += 1; }
          }
          return out;
        }
        """)
    }

    /// Ranges in the code and their class names, outer parts first so inner parts color over them.
    func tokens(_ code: String, language: String) -> [(NSRange, String)] {
        let key = language + "\u{0}" + code
        if let t = cache[key] { return t }
        var out: [(NSRange, String)] = []
        if let arr = ctx.objectForKeyedSubscript("__tokens").call(withArguments: [code, language.lowercased()])?.toArray() {
            for case let a as [Any] in arr where a.count == 3 {
                if let s = a[0] as? NSNumber, let l = a[1] as? NSNumber, let c = a[2] as? String {
                    out.append((NSRange(location: s.intValue, length: l.intValue), c))
                }
            }
        }
        out.sort { $0.0.location != $1.0.location ? $0.0.location < $1.0.location : $0.0.length > $1.0.length }
        if cache.count > 200 { cache.removeAll() }
        cache[key] = out
        return out
    }

    private static func c(_ light: UInt32, _ dark: UInt32) -> NSColor {
        func rgb(_ v: UInt32) -> NSColor {
            NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        }
        return NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? rgb(dark) : rgb(light) }
    }

    // GitHub's code colors, from highlight.js's GitHub light and dark themes.
    static let base = c(0x24292E, 0xC9D1D9)
    private static let red = c(0xD73A49, 0xFF7B72)
    private static let purple = c(0x6F42C1, 0xD2A8FF)
    private static let blue = c(0x005CC5, 0x79C0FF)
    private static let navy = c(0x032F62, 0xA5D6FF)
    private static let orange = c(0xE36209, 0xFFA657)
    private static let gray = c(0x6A737D, 0x8B949E)
    private static let green = c(0x22863A, 0x7EE787)
    private static let section = c(0x005CC5, 0x1F6FEB)
    private static let bullet = c(0x735C0F, 0xF2CC60)
    private static let deletion = c(0xB31D28, 0xFFDCD7)

    /// The color for a highlight.js class list such as "hljs-title function_".
    static func color(for classes: String) -> NSColor? {
        let parts = classes.split(separator: " ").map(String.init)
        if parts.contains("language_") { return red }
        guard let first = parts.first(where: { $0.hasPrefix("hljs-") })?.dropFirst(5) else { return nil }
        switch first {
        case "doctag", "keyword", "template-tag", "template-variable", "type": return red
        case "title": return purple
        case "attr", "attribute", "literal", "meta", "number", "operator", "selector-attr", "selector-class", "selector-id", "variable": return blue
        case "string", "regexp": return navy
        case "built_in", "symbol": return orange
        case "code", "comment", "formula": return gray
        case "name", "quote", "selector-pseudo", "selector-tag", "addition": return green
        case "section": return section
        case "bullet": return bullet
        case "deletion": return deletion
        default: return nil
        }
    }
}
