import Foundation

/// Dependency-free LaTeX math → MathML converter. WebKit renders MathML natively,
/// so no JavaScript or font bundle is needed.
enum LaTeX {
    static func mathML(_ tex: String, display: Bool) -> String {
        let parser = MathParser(Array(tex), display: display)
        return "<math\(display ? " display=\"block\"" : "")>\(parser.parseDocument())</math>"
    }

    /// Environments that are display math on their own when they start a block (`\begin{align}…`).
    static let blockEnvironments: Set<String> = [
        "equation", "align", "alignat", "gather", "multline", "eqnarray", "flalign", "split", "displaymath", "math",
    ]
}

// MARK: - Tables

private let greek: [String: String] = [
    "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ", "epsilon": "ϵ", "varepsilon": "ε", "zeta": "ζ",
    "eta": "η", "theta": "θ", "vartheta": "ϑ", "iota": "ι", "kappa": "κ", "varkappa": "ϰ", "lambda": "λ",
    "mu": "μ", "nu": "ν", "xi": "ξ", "omicron": "ο", "pi": "π", "varpi": "ϖ", "rho": "ρ", "varrho": "ϱ",
    "sigma": "σ", "varsigma": "ς", "tau": "τ", "upsilon": "υ", "phi": "ϕ", "varphi": "φ", "chi": "χ",
    "psi": "ψ", "omega": "ω", "Gamma": "Γ", "Delta": "Δ", "Theta": "Θ", "Lambda": "Λ", "Xi": "Ξ", "Pi": "Π",
    "Sigma": "Σ", "Upsilon": "Υ", "Phi": "Φ", "Psi": "Ψ", "Omega": "Ω",
]

private let identifiers: [String: String] = [
    "hbar": "ℏ", "ell": "ℓ", "Re": "ℜ", "Im": "ℑ", "aleph": "ℵ", "beth": "ℶ", "wp": "℘", "partial": "∂",
    "nabla": "∇", "infty": "∞", "emptyset": "∅", "varnothing": "∅", "angle": "∠", "imath": "ı", "jmath": "ȷ",
    "degree": "°", "top": "⊤", "bot": "⊥", "triangle": "△", "square": "□", "checkmark": "✓",
]

private let operators: [String: String] = [
    "pm": "±", "mp": "∓", "times": "×", "div": "÷", "cdot": "⋅", "ast": "∗", "star": "⋆", "circ": "∘",
    "bullet": "∙", "oplus": "⊕", "ominus": "⊖", "otimes": "⊗", "oslash": "⊘", "odot": "⊙", "cup": "∪",
    "cap": "∩", "setminus": "∖", "wedge": "∧", "land": "∧", "vee": "∨", "lor": "∨", "neg": "¬", "lnot": "¬",
    "leq": "≤", "le": "≤", "geq": "≥", "ge": "≥", "neq": "≠", "ne": "≠", "approx": "≈", "equiv": "≡",
    "sim": "∼", "simeq": "≃", "cong": "≅", "propto": "∝", "ll": "≪", "gg": "≫", "prec": "≺", "succ": "≻",
    "preceq": "⪯", "succeq": "⪰", "subset": "⊂", "supset": "⊃", "subseteq": "⊆", "supseteq": "⊇",
    "in": "∈", "notin": "∉", "ni": "∋", "to": "→", "rightarrow": "→", "leftarrow": "←", "gets": "←",
    "leftrightarrow": "↔", "Rightarrow": "⇒", "Leftarrow": "⇐", "Leftrightarrow": "⇔", "iff": "⟺",
    "implies": "⟹", "impliedby": "⟸", "mapsto": "↦", "uparrow": "↑", "downarrow": "↓", "longrightarrow": "⟶",
    "longleftarrow": "⟵", "longmapsto": "⟼", "hookrightarrow": "↪", "nearrow": "↗", "searrow": "↘",
    "forall": "∀", "exists": "∃", "nexists": "∄", "parallel": "∥", "perp": "⊥", "mid": "∣", "nmid": "∤",
    "vdash": "⊢", "models": "⊨", "ldots": "…", "dots": "…", "cdots": "⋯", "vdots": "⋮", "ddots": "⋱",
    "prime": "′", "dagger": "†", "ddagger": "‡", "S": "§", "P": "¶", "surd": "√", "colon": ":", "cdotp": "⋅",
    "asymp": "≍", "doteq": "≐", "sqcup": "⊔", "sqcap": "⊓", "uplus": "⊎", "amalg": "⨿", "wr": "≀",
    "vert": "|", "Vert": "‖", "lvert": "|", "rvert": "|", "lVert": "‖", "rVert": "‖",
    "langle": "⟨", "rangle": "⟩", "lbrace": "{", "rbrace": "}", "lceil": "⌈", "rceil": "⌉",
    "lfloor": "⌊", "rfloor": "⌋", "lbrack": "[", "rbrack": "]",
]

/// Large operators; the Bool says whether they take limits above/below in display style.
private let bigOperators: [String: (String, Bool)] = [
    "sum": ("∑", true), "prod": ("∏", true), "coprod": ("∐", true), "bigcup": ("⋃", true),
    "bigcap": ("⋂", true), "bigoplus": ("⨁", true), "bigotimes": ("⨂", true), "bigvee": ("⋁", true),
    "bigwedge": ("⋀", true), "biguplus": ("⨄", true), "bigsqcup": ("⨆", true),
    "int": ("∫", false), "iint": ("∬", false), "iiint": ("∭", false), "oint": ("∮", false),
]

private let namedFunctions: Set<String> = [
    "sin", "cos", "tan", "cot", "sec", "csc", "arcsin", "arccos", "arctan", "sinh", "cosh", "tanh", "coth",
    "log", "ln", "lg", "exp", "det", "dim", "ker", "deg", "hom", "arg", "gcd", "lcm", "Pr", "max", "min",
    "sup", "inf", "lim", "limsup", "liminf", "mod", "tr", "rank", "sgn",
]
private let limitFunctions: Set<String> = ["det", "gcd", "Pr", "max", "min", "sup", "inf", "lim", "limsup", "liminf"]

private let accents: [String: (String, Bool)] = [  // (character, stretchy)
    "hat": ("ˆ", false), "widehat": ("ˆ", true), "tilde": ("˜", false), "widetilde": ("˜", true),
    "bar": ("¯", false), "overline": ("¯", true), "vec": ("→", false), "overrightarrow": ("→", true),
    "overleftarrow": ("←", true), "dot": ("˙", false), "ddot": ("¨", false), "dddot": ("⃛", false),
    "acute": ("´", false), "grave": ("`", false), "breve": ("˘", false), "check": ("ˇ", false),
    "mathring": ("˚", false), "overbrace": ("⏞", true),
]
private let underAccents: [String: String] = [
    "underline": "_", "underbrace": "⏟", "underrightarrow": "→", "underleftarrow": "←",
]

private let delimiterNames: [String: String] = [
    "{": "{", "}": "}", "|": "‖", "vert": "|", "Vert": "‖", "lvert": "|", "rvert": "|", "lVert": "‖", "rVert": "‖",
    "langle": "⟨", "rangle": "⟩", "lbrace": "{", "rbrace": "}", "lceil": "⌈", "rceil": "⌉", "lfloor": "⌊",
    "rfloor": "⌋", "lbrack": "[", "rbrack": "]", "backslash": "\\", "uparrow": "↑", "downarrow": "↓",
    "lgroup": "(", "rgroup": ")", "<": "⟨", ">": "⟩",
]

private let bigSizes: [String: String] = ["big": "1.2em", "Big": "1.8em", "bigg": "2.4em", "Bigg": "3em"]

private let spaces: [String: String] = [
    ",": "0.1667em", ":": "0.2222em", ">": "0.2222em", ";": "0.2778em", " ": "0.3333em",
    "quad": "1em", "qquad": "2em", "enspace": "0.5em", "thinspace": "0.1667em", "medspace": "0.2222em",
    "thickspace": "0.2778em",
]

private let textStyles: [String: String] = [
    "text": "", "textrm": "", "textnormal": "", "mbox": "", "hbox": "", "textsf": "", "texttt": "",
    "textbf": "font-weight:bold", "textit": "font-style:italic", "emph": "font-style:italic",
]

/// Commands that take no argument and are dropped (style switches, tags, rules).
private let ignoredCommands: Set<String> = [
    "displaystyle", "textstyle", "scriptstyle", "scriptscriptstyle", "nonumber", "notag", "hline", "cr",
    "newline", "bf", "rm", "it", "mathstrut", "strut", "allowbreak", "relax", "left.", "protect", "centering",
]
/// Commands whose single argument is dropped.
private let ignoredWithArgument: Set<String> = ["tag", "label", "hspace", "vspace", "hskip", "kern", "mkern", "mskip", "phantom", "vphantom", "hphantom", "ref", "eqref"]
/// Commands that just pass their single argument through.
private let passThrough: Set<String> = ["mathbin", "mathrel", "mathop", "mathord", "mathpunct", "mathinner", "mathclose", "mathopen", "displaylines", "ensuremath"]

private enum Variant { case italic, roman, bold, boldItalic, blackboard, script, fraktur, sans, mono }

private struct Alphabet {
    let upper: UInt32, lower: UInt32, digit: UInt32?
    var exceptions: [Character: UInt32] = [:]

    func map(_ ch: Character) -> Character {
        if let e = exceptions[ch], let s = Unicode.Scalar(e) { return Character(s) }
        guard let a = ch.asciiValue else { return ch }
        let base: UInt32
        switch a {
        case 65...90: base = upper + UInt32(a - 65)
        case 97...122: base = lower + UInt32(a - 97)
        case 48...57: guard let d = digit else { return ch }; base = d + UInt32(a - 48)
        default: return ch
        }
        return Unicode.Scalar(base).map(Character.init) ?? ch
    }
}

private func alphabet(for variant: Variant) -> Alphabet? {
    switch variant {
    case .italic, .roman: return nil
    case .bold: return Alphabet(upper: 0x1D400, lower: 0x1D41A, digit: 0x1D7CE)
    case .boldItalic: return Alphabet(upper: 0x1D468, lower: 0x1D482, digit: 0x1D7CE)
    case .sans: return Alphabet(upper: 0x1D5A0, lower: 0x1D5BA, digit: 0x1D7E2)
    case .mono: return Alphabet(upper: 0x1D670, lower: 0x1D68A, digit: 0x1D7F6)
    case .script:
        return Alphabet(upper: 0x1D49C, lower: 0x1D4B6, digit: nil, exceptions: [
            "B": 0x212C, "E": 0x2130, "F": 0x2131, "H": 0x210B, "I": 0x2110, "L": 0x2112, "M": 0x2133, "R": 0x211B,
            "e": 0x212F, "g": 0x210A, "o": 0x2134,
        ])
    case .fraktur:
        return Alphabet(upper: 0x1D504, lower: 0x1D51E, digit: nil, exceptions: [
            "C": 0x212D, "H": 0x210C, "I": 0x2111, "R": 0x211C, "Z": 0x2128,
        ])
    case .blackboard:
        return Alphabet(upper: 0x1D538, lower: 0x1D552, digit: 0x1D7D8, exceptions: [
            "C": 0x2102, "H": 0x210D, "N": 0x2115, "P": 0x2119, "Q": 0x211A, "R": 0x211D, "Z": 0x2124,
        ])
    }
}

// MARK: - Parser

private struct Base {
    enum Limits { case none, display, always }
    var mml: String
    var limits = Limits.none
    var spaceAfter = false
}

private final class MathParser {
    let c: [Character]
    var pos = 0
    let display: Bool
    var variant = Variant.italic

    init(_ chars: [Character], display: Bool) {
        c = chars
        self.display = display
    }

    // MARK: Scanning helpers

    var atEnd: Bool { pos >= c.count }
    func peek(_ offset: Int = 0) -> Character? { pos + offset < c.count ? c[pos + offset] : nil }
    func skipSpaces() { while let ch = peek(), ch.isWhitespace { pos += 1 } }

    func hasPrefix(_ s: String) -> Bool {
        let a = Array(s)
        return pos + a.count <= c.count && Array(c[pos..<(pos + a.count)]) == a
    }

    func atCommand(_ name: String) -> Bool {
        hasPrefix("\\" + name) && !(peek(name.count + 1)?.isLetter ?? false)
    }

    func atTerminator() -> Bool {
        guard let ch = peek() else { return true }
        return ch == "}" || ch == "&" || hasPrefix("\\\\") || atCommand("end") || atCommand("right")
    }

    func readCommandName() -> String {
        pos += 1  // backslash
        guard let first = peek() else { return "" }
        pos += 1
        var name = String(first)
        if first.isLetter { while let l = peek(), l.isLetter { name.append(l); pos += 1 } }
        return name
    }

    /// Raw text between braces (balanced), without parsing it.
    func readRawGroup() -> String {
        skipSpaces()
        guard peek() == "{" else { return "" }
        pos += 1
        var depth = 1, out = ""
        while let ch = peek() {
            pos += 1
            if ch == "\\", let next = peek() { out.append(ch); out.append(next); pos += 1; continue }
            if ch == "{" { depth += 1 } else if ch == "}" { depth -= 1; if depth == 0 { break } }
            out.append(ch)
        }
        return out
    }

    func convert(_ tex: String) -> String { MathParser(Array(tex), display: false).parseDocument() }

    // MARK: Output helpers

    func row(_ items: [String]) -> String {
        items.count == 1 ? items[0] : "<mrow>\(items.joined())</mrow>"
    }

    func esc(_ s: String) -> String { escapeHTML(s) }

    func mo(_ s: String, _ attrs: String = "") -> String { "<mo\(attrs)>\(esc(s))</mo>" }

    func mi(_ s: String) -> String {
        let styled = alphabet(for: variant).map { a in String(s.map(a.map)) } ?? s
        let isUpperGreek = s.unicodeScalars.first.map { (0x391...0x3A9).contains($0.value) } ?? false
        var attrs = ""
        if variant != .italic || isUpperGreek || styled != s { attrs = " mathvariant=\"normal\"" }
        if (variant == .bold || variant == .boldItalic) && styled == s { attrs += " style=\"font-weight:bold\"" }
        return "<mi\(attrs)>\(esc(styled))</mi>"
    }

    func mn(_ s: String) -> String {
        let styled = alphabet(for: variant).map { a in String(s.map(a.map)) } ?? s
        return "<mn>\(styled)</mn>"
    }

    func mspace(_ width: String) -> String { "<mspace width=\"\(width)\"/>" }

    func withVariant(_ v: Variant, _ body: () -> String) -> String {
        let saved = variant
        variant = v
        defer { variant = saved }
        return body()
    }

    // MARK: Grammar

    func parseDocument() -> String {
        var out: [String] = []
        while !atEnd {
            out += parseRow()
            if !atEnd { skipStray() }
        }
        return out.joined()
    }

    func skipStray() {
        if hasPrefix("\\\\") { pos += 2 } else if peek() == "\\" { _ = readCommandName() } else { pos += 1 }
    }

    func parseRow() -> [String] {
        var items: [String] = []
        while true {
            skipSpaces()
            if atTerminator() { break }
            if atCommand("over") {
                pos += 5
                let den = parseRow()
                return ["<mfrac>\(row(items.isEmpty ? ["<mrow></mrow>"] : items))\(row(den.isEmpty ? ["<mrow></mrow>"] : den))</mfrac>"]
            }
            if let item = parseItem() { items.append(item) }
        }
        return items
    }

    func parseGroup() -> String {
        pos += 1  // {
        let items = parseRow()
        if peek() == "}" { pos += 1 }
        return items.isEmpty ? "<mrow></mrow>" : row(items)
    }

    func parseArg() -> String {
        skipSpaces()
        if peek() == "{" { return parseGroup() }
        if atTerminator() { return "<mrow></mrow>" }
        let b = parseBase(single: true).mml
        return b.isEmpty ? "<mrow></mrow>" : b
    }

    func parseItem() -> String? {
        var base: Base
        if peek() == "^" || peek() == "_" { base = Base(mml: "<mrow></mrow>") } else { base = parseBase(single: false) }

        var sub: String?, sup: String?, primes = ""
        scripts: while true {
            skipSpaces()
            switch peek() {
            case "^": pos += 1; sup = parseArg()
            case "_": pos += 1; sub = parseArg()
            case "'": pos += 1; primes += "′"
            case "\\" where atCommand("limits"): pos += 7; base.limits = .always
            case "\\" where atCommand("nolimits"): pos += 9; base.limits = .none
            default: break scripts
            }
        }
        if !primes.isEmpty { sup = row([mo(primes, " lspace=\"0\" rspace=\"0\""), sup].compactMap { $0 }) }

        if sub == nil && sup == nil {
            if base.mml.isEmpty { return nil }
            if base.spaceAfter {
                skipSpaces()
                let next = peek()
                return "<mrow>\(base.mml)\(next == "(" || next == "[" || atTerminator() ? "" : mspace("0.1667em"))</mrow>"
            }
            return base.mml
        }
        let limits = base.limits == .always || (base.limits == .display && display)
        let b = base.mml.isEmpty ? "<mrow></mrow>" : base.mml
        switch (sub, sup) {
        case let (s?, nil): return "<\(limits ? "munder" : "msub")>\(b)\(s)</\(limits ? "munder" : "msub")>"
        case let (nil, p?): return "<\(limits ? "mover" : "msup")>\(b)\(p)</\(limits ? "mover" : "msup")>"
        case let (s?, p?): return "<\(limits ? "munderover" : "msubsup")>\(b)\(s)\(p)</\(limits ? "munderover" : "msubsup")>"
        default: return b
        }
    }

    func parseBase(single: Bool) -> Base {
        guard let ch = peek() else { return Base(mml: "") }
        switch ch {
        case "{": return Base(mml: parseGroup())
        case "\\": return parseCommand()
        case "$": pos += 1; return Base(mml: "")
        case "~": pos += 1; return Base(mml: mspace("0.3333em"))
        case _ where ch.isLetter:
            pos += 1
            return Base(mml: mi(String(ch)))
        case _ where ch.isNumber:
            var s = String(ch)
            pos += 1
            while !single, let d = peek(), d.isNumber || (d == "." && (peek(1)?.isNumber ?? false)) { s.append(d); pos += 1 }
            return Base(mml: mn(s))
        case "-": pos += 1; return Base(mml: mo("−"))
        case "*": pos += 1; return Base(mml: mo("∗"))
        case "(", ")", "[", "]", "|": pos += 1; return Base(mml: mo(String(ch), " stretchy=\"false\""))
        case ".", "?", "#", "@", "`", "\"", "'": pos += 1; return Base(mml: mo(String(ch), " lspace=\"0\" rspace=\"0\""))
        default: pos += 1; return Base(mml: mo(String(ch)))
        }
    }

    // MARK: Commands

    func parseCommand() -> Base {
        let name = readCommandName()
        if name.isEmpty { return Base(mml: "") }

        if let g = greek[name] { return Base(mml: mi(g)) }
        if let s = identifiers[name] { return Base(mml: "<mi mathvariant=\"normal\">\(s)</mi>") }
        if let s = operators[name] { return Base(mml: mo(s)) }
        if let (s, limits) = bigOperators[name] { return Base(mml: mo(s), limits: limits ? .display : .none) }
        if namedFunctions.contains(name) {
            return Base(mml: "<mi>\(name)</mi>", limits: limitFunctions.contains(name) ? .display : .none, spaceAfter: true)
        }
        if let w = spaces[name] { return Base(mml: mspace(w)) }
        if let (ch, wide) = accents[name] {
            let arg = parseArg()
            let attrs = wide ? " stretchy=\"true\"" : " stretchy=\"false\""
            let limits: Base.Limits = name == "overbrace" ? .always : .none
            return Base(mml: "<mover accent=\"true\">\(arg)\(mo(ch, attrs))</mover>", limits: limits)
        }
        if let ch = underAccents[name] {
            let arg = parseArg()
            return Base(mml: "<munder accentunder=\"true\">\(arg)\(mo(ch, " stretchy=\"true\""))</munder>", limits: name == "underbrace" ? .always : .none)
        }
        if let style = textStyles[name] {
            let text = rawText(readRawGroup())
            return Base(mml: "<mtext\(style.isEmpty ? "" : " style=\"\(style)\"")>\(esc(text))</mtext>")
        }
        if ignoredCommands.contains(name) { return Base(mml: "") }
        if ignoredWithArgument.contains(name) { _ = readRawGroup(); return Base(mml: "") }
        if passThrough.contains(name) { return Base(mml: parseArg()) }
        if let size = bigSizes[name.hasSuffix("l") || name.hasSuffix("r") || name.hasSuffix("m") ? String(name.dropLast()) : name] {
            return Base(mml: delimiter(readDelimiter(), " minsize=\"\(size)\" maxsize=\"\(size)\""))
        }

        switch name {
        case "begin": return parseEnvironment()
        case "left": return parseLeftRight()
        case "middle": return Base(mml: delimiter(readDelimiter(), ""))
        case "frac", "cfrac", "dfrac", "tfrac":
            let (a, b) = (parseArg(), parseArg())
            let frac = "<mfrac>\(a)\(b)</mfrac>"
            if name == "dfrac" || name == "cfrac" { return Base(mml: "<mstyle displaystyle=\"true\" scriptlevel=\"0\">\(frac)</mstyle>") }
            if name == "tfrac" { return Base(mml: "<mstyle displaystyle=\"false\" scriptlevel=\"0\">\(frac)</mstyle>") }
            return Base(mml: frac)
        case "binom", "dbinom", "tbinom":
            let (a, b) = (parseArg(), parseArg())
            return Base(mml: "<mrow>\(mo("(", " stretchy=\"true\""))<mfrac linethickness=\"0\">\(a)\(b)</mfrac>\(mo(")", " stretchy=\"true\""))</mrow>")
        case "sqrt":
            skipSpaces()
            if peek() == "[" {
                var index = ""
                pos += 1
                while let ch = peek(), ch != "]" { index.append(ch); pos += 1 }
                pos += 1
                return Base(mml: "<mroot>\(parseArg())<mrow>\(convert(index))</mrow></mroot>")
            }
            return Base(mml: "<msqrt>\(parseArg())</msqrt>")
        case "mathrm", "mathnormal", "rmfamily": return Base(mml: withVariant(.roman) { parseArg() })
        case "mathbf", "bold", "mathbfit": return Base(mml: withVariant(.bold) { parseArg() })
        case "boldsymbol", "bm", "pmb": return Base(mml: withVariant(.boldItalic) { parseArg() })
        case "mathit": return Base(mml: withVariant(.italic) { parseArg() })
        case "mathsf": return Base(mml: withVariant(.sans) { parseArg() })
        case "mathtt": return Base(mml: withVariant(.mono) { parseArg() })
        case "mathbb", "Bbb": return Base(mml: withVariant(.blackboard) { parseArg() })
        case "mathcal", "mathscr", "cal": return Base(mml: withVariant(.script) { parseArg() })
        case "mathfrak": return Base(mml: withVariant(.fraktur) { parseArg() })
        case "operatorname":
            let star = peek() == "*"
            if star { pos += 1 }
            let saved = pos
            let text = readRawGroup()
            if !text.isEmpty, text.allSatisfy(\.isLetter) {
                return Base(mml: "<mi>\(esc(text))</mi>", limits: star ? .display : .none, spaceAfter: true)
            }
            pos = saved
            return Base(mml: withVariant(.roman) { parseArg() }, limits: star ? .display : .none, spaceAfter: true)
        case "overset", "stackrel":
            let (top, base) = (parseArg(), parseArg())
            return Base(mml: "<mover>\(base)\(top)</mover>")
        case "underset":
            let (bottom, base) = (parseArg(), parseArg())
            return Base(mml: "<munder>\(base)\(bottom)</munder>")
        case "xrightarrow", "xleftarrow", "xRightarrow", "xLeftarrow", "xleftrightarrow":
            let arrows = ["xrightarrow": "→", "xleftarrow": "←", "xRightarrow": "⇒", "xLeftarrow": "⇐", "xleftrightarrow": "↔"]
            var below: String?
            skipSpaces()
            if peek() == "[" {
                var s = ""
                pos += 1
                while let ch = peek(), ch != "]" { s.append(ch); pos += 1 }
                pos += 1
                below = convert(s)
            }
            let above = parseArg()
            let arrow = mo(arrows[name] ?? "→", " stretchy=\"true\"")
            return Base(mml: below.map { "<munderover>\(arrow)<mrow>\($0)</mrow>\(above)</munderover>" } ?? "<mover>\(arrow)\(above)</mover>")
        case "substack", "subarray":
            if name == "subarray" { _ = readRawGroup() }
            skipSpaces()
            guard peek() == "{" else { return Base(mml: "") }
            pos += 1
            let rows = parseTableRows()
            if peek() == "}" { pos += 1 }
            return Base(mml: table(rows) { _ in "center" })
        case "not":
            skipSpaces()
            if peek() == "=" { pos += 1; return Base(mml: mo("≠")) }
            let next = parseBase(single: true)
            return Base(mml: next.mml.replacingOccurrences(of: "∈", with: "∉").replacingOccurrences(of: "</mo>", with: "\u{338}</mo>").replacingOccurrences(of: "∉\u{338}", with: "∉"))
        case "textcolor", "color":
            let color = String(readRawGroup().filter { $0.isLetter || $0.isNumber || $0 == "#" })
            let content = name == "color" ? row(parseRow()) : parseArg()
            return Base(mml: "<mrow style=\"color:\(color)\">\(content)</mrow>")
        case "boxed":
            return Base(mml: "<mrow style=\"border:1px solid currentColor;padding:0.25em 0.4em\">\(parseArg())</mrow>")
        case "bmod": return Base(mml: "<mrow>\(mspace("0.2222em"))<mi>mod</mi>\(mspace("0.2222em"))</mrow>")
        case "pmod":
            return Base(mml: "<mrow>\(mspace("1em"))\(mo("(", " stretchy=\"false\""))<mi>mod</mi>\(mspace("0.3333em"))\(parseArg())\(mo(")", " stretchy=\"false\""))</mrow>")
        case "{", "}": return Base(mml: mo(name, " stretchy=\"false\""))
        case "|": return Base(mml: mo("‖"))
        case "!": return Base(mml: "")
        case "-", "/", "\\", "limits", "nolimits": return Base(mml: "")
        case "end", "right": return Base(mml: "")
        default:
            if name.count == 1, !(name.first!.isLetter) { return Base(mml: mo(name)) }
            return Base(mml: "<mtext style=\"color:#d1242f\">\(esc("\\" + name))</mtext>")
        }
    }

    /// Plain text inside \text{…}: drops backslashes before punctuation, keeps spaces non-collapsing.
    func rawText(_ s: String) -> String {
        var out = "", chars = Array(s)[...]
        while let ch = chars.popFirst() {
            if ch == "\\", let next = chars.first, !next.isLetter { out.append(next); chars.removeFirst(); continue }
            out.append(ch == " " ? "\u{00A0}" : ch)
        }
        return out
    }

    // MARK: Delimiters

    func readDelimiter() -> String? {
        skipSpaces()
        guard let ch = peek() else { return nil }
        if ch == "\\" {
            let name = readCommandName()
            return delimiterNames[name] ?? operators[name] ?? name
        }
        pos += 1
        if ch == "." { return nil }
        return delimiterNames[String(ch)] ?? String(ch)
    }

    func delimiter(_ d: String?, _ extra: String) -> String {
        d.map { mo($0, " fence=\"true\" stretchy=\"true\"\(extra)") } ?? ""
    }

    func parseLeftRight() -> Base {
        let open = readDelimiter()
        let items = parseRow()
        var close: String?
        if atCommand("right") { pos += 6; close = readDelimiter() }
        return Base(mml: "<mrow>\(delimiter(open, ""))\(items.joined())\(delimiter(close, ""))</mrow>")
    }

    // MARK: Environments and tables

    /// Cells separated by `&`, rows by `\\`; stops at `\end` or a closing brace.
    func parseTableRows() -> [[String]] {
        var rows: [[String]] = [[]]
        while true {
            let items = parseRow()
            rows[rows.count - 1].append(items.isEmpty ? "<mrow></mrow>" : row(items))
            if peek() == "&" { pos += 1; continue }
            if hasPrefix("\\\\") {
                pos += 2
                skipSpaces()
                if peek() == "[" { while let ch = peek(), ch != "]" { pos += 1 }; pos += 1 }
                rows.append([])
                continue
            }
            break
        }
        if rows.count > 1, rows[rows.count - 1] == ["<mrow></mrow>"] { rows.removeLast() }
        return rows
    }

    func table(_ rows: [[String]], align: (Int) -> String) -> String {
        let body = rows.map { cells in
            "<mtr>" + cells.enumerated().map { i, cell in
                "<mtd style=\"text-align:\(align(i));padding:0.2em 0.35em\">\(cell)</mtd>"
            }.joined() + "</mtr>"
        }.joined()
        return "<mtable>\(body)</mtable>"
    }

    func parseEnvironment() -> Base {
        let raw = readRawGroup()
        let name = raw.hasSuffix("*") ? String(raw.dropLast()) : raw
        var columns = ""
        if name == "array" { columns = readRawGroup().filter { "lcr".contains($0) } }
        let rows = parseTableRows()
        if atCommand("end") { pos += 4; _ = readRawGroup() }

        let fences: [String: (String, String)] = [
            "pmatrix": ("(", ")"), "bmatrix": ("[", "]"), "Bmatrix": ("{", "}"),
            "vmatrix": ("|", "|"), "Vmatrix": ("‖", "‖"),
        ]
        func wrap(_ t: String, _ open: String?, _ close: String?) -> Base {
            let o = open.map { mo($0, " fence=\"true\" stretchy=\"true\"") } ?? ""
            let cl = close.map { mo($0, " fence=\"true\" stretchy=\"true\"") } ?? ""
            return Base(mml: "<mrow>\(o)\(t)\(cl)</mrow>")
        }
        switch name {
        case "cases", "dcases":
            return wrap(table(rows) { _ in "left" }, "{", nil)
        case "rcases":
            return wrap(table(rows) { _ in "left" }, nil, "}")
        case "aligned", "align", "alignat", "flalign", "eqnarray", "split", "alignedat":
            return Base(mml: table(rows) { $0 % 2 == 0 ? "right" : "left" })
        case "array":
            return Base(mml: table(rows) { i in
                let letter = i < columns.count ? columns[columns.index(columns.startIndex, offsetBy: i)] : "c"
                return letter == "l" ? "left" : letter == "r" ? "right" : "center"
            })
        default:
            if let (o, cl) = fences[name] { return wrap(table(rows) { _ in "center" }, o, cl) }
            return Base(mml: table(rows) { _ in "center" })
        }
    }
}
