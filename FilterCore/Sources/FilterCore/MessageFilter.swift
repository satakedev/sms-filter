/// Ponto de encaixe do futuro modelo Core ML.
public protocol MessageModel: Sendable {
    /// Categoria mais provável e a confiança nela, de 0 a 1.
    func predict(_ message: Message) -> (category: Category, confidence: Double)?
}

/// Aplica as regras e, só quando elas não decidem, consulta o modelo.
public struct MessageFilter: Sendable {
    /// Spam exige mais certeza: depois que uma conversa cai em spam, o iOS
    /// pode parar de consultar o app para as próximas mensagens dela.
    static let spamThreshold = 0.95
    static let defaultThreshold = 0.75

    private let rules = RuleClassifier()
    private let model: (any MessageModel)?

    public init(model: (any MessageModel)? = nil) {
        self.model = model
    }

    public func classify(_ message: Message) -> Classification {
        let ruled = rules.classify(message)
        guard ruled.category == .unknown, let prediction = model?.predict(message) else {
            return ruled
        }
        let threshold = prediction.category == .spam ? Self.spamThreshold : Self.defaultThreshold
        guard prediction.confidence >= threshold else { return ruled }
        return Classification(prediction.category, reason: "Classificado pelo modelo")
    }
}
