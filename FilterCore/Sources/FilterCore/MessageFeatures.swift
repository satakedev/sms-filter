import Foundation

/// Sinais extraídos de um SMS, já normalizados para as regras.
struct MessageFeatures {
    /// Texto em minúsculas, sem acentos nem caracteres invisíveis.
    let text: String
    /// Domínios dos links, sem "www.".
    let hosts: [String]
    /// Celular ou telefone comum, em vez de número curto ou nome de empresa.
    let isFromPhoneNumber: Bool

    init(_ message: Message) {
        text = Self.normalize(message.body)
        hosts = Self.hosts(in: text)
        isFromPhoneNumber = Self.isPhoneNumber(message.sender)
    }

    func matches(_ pattern: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    func count(_ patterns: [String]) -> Int {
        patterns.filter(matches).count
    }

    static func normalize(_ body: String) -> String {
        let visible = String(String.UnicodeScalarView(
            body.unicodeScalars.filter { $0.properties.generalCategory != .format }
        ))
        return visible
            .precomposedStringWithCompatibilityMapping
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pt_BR"))
            .lowercased()
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    static func hosts(in text: String) -> [String] {
        // Com esquema aceita qualquer domínio. Sem esquema, só terminações
        // conhecidas, para "amanha.obrigado" não virar link.
        let pattern = "https?://[a-z0-9.-]+"
            + "|(?<![a-z0-9@.-])(?:[a-z0-9-]+\\.)+"
            + "(?:com|net|org|br|co|me|ly|gd|gl|link|site|online|shop|store|top|xyz|info|app|vip|club|click|live|bet|cc|io)"
            + "(?![a-z0-9-]|\\.[a-z0-9])"
        var hosts: [String] = []
        var start = text.startIndex
        while let range = text.range(of: pattern, options: .regularExpression, range: start..<text.endIndex) {
            var host = text[range].replacingOccurrences(of: "^https?://", with: "", options: .regularExpression)
            if host.hasPrefix("www.") { host.removeFirst(4) }
            hosts.append(host.trimmingCharacters(in: CharacterSet(charactersIn: ".-")))
            start = range.upperBound
        }
        return hosts
    }

    static func isPhoneNumber(_ sender: String?) -> Bool {
        guard let sender, !sender.contains(where: \.isLetter) else { return false }
        return sender.filter(\.isNumber).count >= 8
    }
}
