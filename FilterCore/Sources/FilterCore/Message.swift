/// Um SMS como a extensão o recebe do iOS.
public struct Message: Sendable {
    public let sender: String?
    public let body: String

    public init(sender: String?, body: String) {
        self.sender = sender
        self.body = body
    }
}

public enum Category: String, CaseIterable, Sendable {
    /// Códigos de verificação e alertas de segurança ou de compra.
    case important
    /// Entregas, faturas, consultas e outros avisos de rotina.
    case transaction
    case promotion
    case spam
    /// Sem sinal suficiente. A mensagem segue o caminho normal do iOS.
    case unknown
}

public struct Classification: Equatable, Sendable {
    public let category: Category
    /// Explicação curta, mostrada na tela de teste do app.
    public let reason: String

    public init(_ category: Category, reason: String) {
        self.category = category
        self.reason = reason
    }
}
