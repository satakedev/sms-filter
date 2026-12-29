/// Regras para SMS em português do Brasil. Em caso de dúvida, não filtra.
struct RuleClassifier: Sendable {
    func classify(_ message: Message) -> Classification {
        let features = MessageFeatures(message)

        if let reason = spamReason(features) {
            return Classification(.spam, reason: reason)
        }
        if isVerificationCode(features) {
            return Classification(.important, reason: "Código de verificação")
        }
        if features.matches(Self.accountAlert) {
            return Classification(.important, reason: "Alerta de compra ou de segurança")
        }

        let promotion = features.count(Self.promotion)
        let transaction = features.count(Self.transaction)
        if promotion > transaction {
            return Classification(.promotion, reason: "Linguagem de oferta")
        }
        if transaction > 0 {
            return Classification(.transaction, reason: "Aviso de entrega, conta ou agendamento")
        }
        return Classification(.unknown, reason: "Nenhuma regra se aplica")
    }

    // MARK: - Spam

    /// Toda regra de spam pede dois sinais juntos, nunca uma palavra só.
    private func spamReason(_ f: MessageFeatures) -> String? {
        let hasLink = !f.hosts.isEmpty
        let asksToChat = f.matches("\\b(whatsapp|whats|zap|telegram|wa\\.me|t\\.me)\\b")

        if f.isFromPhoneNumber, f.hosts.contains(where: Self.imitatesBrand) {
            return "Link imita uma empresa conhecida"
        }
        if hasLink, !f.hosts.allSatisfy(Self.isOfficial), f.isFromPhoneNumber, f.matches(Self.threat) {
            return "Ameaça ou urgência com link"
        }
        if f.isFromPhoneNumber, f.matches(Self.accountAlert), f.matches(Self.callUs) {
            return "Falsa central de atendimento"
        }
        if f.matches(Self.gambling), hasLink || asksToChat {
            return "Propaganda de apostas"
        }
        if f.matches(Self.easyMoney), hasLink || asksToChat {
            return "Promessa de dinheiro fácil"
        }
        if f.matches(Self.newNumber), f.matches("\\b(pix|transfer\\w*|deposit\\w*|pagar|pagamento|boleto)\\b") {
            return "Golpe do número novo"
        }
        return nil
    }

    private static let threat =
        "\\b(bloquead[oa]|suspens[oa]|cancelad[oa]|irregular\\w*|regulariz\\w+|pendencia|retid[oa]|taxad[oa]|"
        + "tax[ae] (de importacao|alfandegaria|pendente)|ultimo aviso|evite (o )?(bloqueio|cancelamento|multa)|"
        + "expira\\w* hoje|intimacao|divida ativa)\\b"
    private static let callUs =
        "\\b(ligue|ligar|contate|central|entre em contato)\\b.*\\b(0800|400\\d|3\\d{3}|\\d{4,5}[- ]?\\d{4})"
    private static let gambling =
        "\\b(cassino|casino|tigrinho|fortune tiger|(giros|rodadas) gratis|aposte|apostas?|jackpot|slots?)\\b"
    private static let easyMoney =
        "\\b(renda extra|ganhe ate r\\$|(ganhe|ganhar|receba) r\\$ ?[\\d.,]+ (por|ao|a cada) (dia|hora)|"
        + "trabalh\\w+ (de|em) casa|meio periodo|dinheiro facil)"
    private static let newNumber =
        "\\b(troquei de (numero|celular|chip)|(meu )?(novo numero|numero novo)|celular (quebrou|caiu|estragou))\\b"

    /// Marcas mais imitadas e os domínios que elas usam.
    private static let brands: [(name: String, domains: [String])] = [
        ("correios", ["correios.com.br"]),
        ("nubank", ["nubank.com.br"]),
        ("itau", ["itau.com.br"]),
        ("bradesco", ["bradesco.com.br", "bradescocartoes.com.br", "bradescoseguros.com.br"]),
        ("santander", ["santander.com.br"]),
        ("serasa", ["serasa.com.br", "serasaexperian.com.br"]),
        ("mercadolivre", ["mercadolivre.com.br", "mercadolivre.com"]),
        ("receita", ["gov.br"]),
        ("detran", ["gov.br"]),
        ("govbr", ["gov.br"]),
    ]

    private static func belongs(_ host: String, to domain: String) -> Bool {
        host == domain || host.hasSuffix("." + domain)
    }

    private static func isOfficial(_ host: String) -> Bool {
        brands.contains { $0.domains.contains { belongs(host, to: $0) } }
    }

    private static func imitatesBrand(_ host: String) -> Bool {
        guard !isOfficial(host) else { return false }
        // Compara pedaços inteiros: "receitas.com" não imita a Receita.
        let parts = host.split { $0 == "." || $0 == "-" }.map(String.init)
        return brands.contains { parts.contains($0.name) }
    }

    // MARK: - Mensagens legítimas

    private func isVerificationCode(_ f: MessageFeatures) -> Bool {
        let word = "\\b(codigo|cod|senha|token|otp|pin|code)\\b"
        let code = "(?<![\\d.,/$-])(\\d{4,8}|\\d{3}[- ]\\d{3}|[a-z]-\\d{4,8})(?![\\d/-]|[.,]\\d)"
        let notACode = "\\b(cupom|desconto|rastre\\w*|promo\\w*|boleto|codigo de barras)\\b"
        return f.matches("(\(word).{0,60}\(code)|\(code).{0,40}\(word))") && !f.matches(notACode)
    }

    private static let accountAlert =
        "\\b((compra|transacao|pix|saque|transferencia)\\b.{0,40}\\b(aprovad[oa]|recusad[oa]|negad[oa]|recebid[oa]|realizad[oa]|enviad[oa]|no valor)|"
        + "(novo|tentativa de) (acesso|login)|(acesso|login) (suspeito|em novo)|"
        + "nao reconhece( (essa|esta|a) (compra|transacao))?)\\b"

    private static let transaction = [
        "\\b(pedido|encomenda|objeto|pacote)\\b",
        "\\b(saiu para entrega|entregue|entregador|retirada|rastre\\w*)\\b",
        "\\b(fatura|boleto|vencimento|vence|debito automatico)\\b",
        "\\b(consulta|exame|agendamento|agendad[oa]|horario marcado)\\b",
        "\\b(reserva|check-?in|embarque|voo)\\b",
        "\\b(protocolo|chamado|visita tecnica)\\b",
        "\\bpagamento (recebido|confirmado|aprovado)\\b",
    ]

    private static let promotion = [
        "\\b(desconto|descontos|cupom|cashback)\\b",
        "\\b(oferta|ofertas|promocao|promocoes|promo|liquidacao|black friday)\\b",
        "\\d ?% ?(off|de desconto)",
        "\\b(aproveite|imperdivel|corra|so hoje|ultimas unidades|garanta)\\b",
        "\\bfrete gratis\\b",
        "\\b(emprestimo|credito (pre-?aprovado|liberado)|consignado)\\b",
        "\\b(assine|contrate|migre|recarregue)\\b",
        "\\b(sair|parar|pare)\\b.{0,20}\\b(cancelar|receber)\\b",
    ]
}
