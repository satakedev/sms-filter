import XCTest
@testable import FilterCore

/// Todos os textos aqui são inventados. Não cole SMS reais: o repositório é público.
final class MessageFilterTests: XCTestCase {
    private let phone = "+5511900000000"
    private let short = "28000"

    private func check(
        _ expected: FilterCore.Category, from sender: String?, _ bodies: [String],
        file: StaticString = #filePath, line: UInt = #line
    ) {
        for body in bodies {
            let result = MessageFilter().classify(Message(sender: sender, body: body))
            XCTAssertEqual(result.category, expected, "\(body) [\(result.reason)]", file: file, line: line)
        }
    }

    func testVerificationCodes() {
        let bodies = [
            "Seu código de verificação é 482913. Não compartilhe.",
            "482913 é o seu código do WhatsApp",
            "G-482913 is your Google verification code.",
            "Use a senha 7391 para confirmar o acesso.",
            "Seu código: 482-913. Não compartilhe com ninguém: https://exemplo.com/ajuda",
        ]
        check(.important, from: short, bodies)
        check(.important, from: phone, bodies)
        check(.important, from: nil, bodies)
    }

    func testAccountAlerts() {
        check(.important, from: short, [
            "Compra aprovada no cartão final 1234, R$ 89,90 em MERCADO TESTE.",
            "Pix recebido: R$ 50,00 de Fulano.",
            "Compra de R$ 900,00 aprovada. Não reconhece? Ligue 0800 000 0000.",
            "Novo acesso à sua conta em um iPhone. Foi você?",
        ])
    }

    func testTransactions() {
        check(.transaction, from: short, [
            "Seu pedido 12345 saiu para entrega e chega hoje.",
            "Sua fatura fecha amanhã. Vencimento em 10/01.",
            "Lembrete: consulta agendada para 05/01 às 14h.",
            "Objeto postado. Use o código de rastreio 12345678 em correios.com.br",
        ])
    }

    func testPromotions() {
        check(.promotion, from: short, [
            "Só hoje: 30% OFF em todo o site! Aproveite: loja.com.br",
            "Use o cupom VERAO2027 e ganhe frete grátis.",
            "Empréstimo com crédito pré-aprovado. Contrate pelo app.",
        ])
        check(.promotion, from: short, ["Use o código 2027 e ganhe desconto na loja."])
    }

    func testSpam() {
        check(.spam, from: phone, [
            "Correios: sua encomenda foi retida. Pague a taxa: http://correios-entrega.top/x",
            "Seu CPF está irregular. Regularize agora: bit.ly/abc123",
            "Compra aprovada de R$ 2.899,00. Não reconhece? Ligue 0800 000 0000.",
            "Mãe, meu celular quebrou, esse é meu novo número. Consegue fazer um pix pra mim?",
            "Ganhe R$ 300 por dia trabalhando de casa. Chama no WhatsApp",
            "Cassino online: 100 rodadas grátis no cadastro! jogo.bet",
        ])
    }

    func testSpamSurvivesInvisibleCharactersAndAccents() {
        check(.spam, from: phone, ["Sua conta foi blo\u{200B}quêada. Acesse https://conta.exemplo.xyz"])
    }

    func testLegitimateMessagesAreNotSpam() {
        let bodies = [
            "Oi, aqui é o João. Troquei de número, salva aí!",
            "Mãe, faz um pix pra padaria?",
            "A reunião foi cancelada, te ligo amanhã.",
            "Olha essa receita: https://receitas.com/bolo",
            "Seu objeto está disponível em https://rastreamento.correios.com.br",
            "Vou trabalhar de casa hoje",
        ]
        for sender in [phone, short] {
            for body in bodies {
                let result = MessageFilter().classify(Message(sender: sender, body: body))
                XCTAssertNotEqual(result.category, .spam, "\(body) [\(result.reason)]")
            }
        }
    }

    func testUnknown() {
        check(.unknown, from: phone, ["Oi, tudo bem? Chego em 10 minutos.", "", "👍"])
    }

    // MARK: - Links

    func testHosts() {
        XCTAssertEqual(MessageFeatures.hosts(in: "veja https://www.loja.com.br/a e bit.ly/x."), ["loja.com.br", "bit.ly"])
        XCTAssertEqual(MessageFeatures.hosts(in: "ate amanha.obrigado, r$ 10.50 fulano@loja.com"), [])
    }

    // MARK: - Modelo

    private struct StubModel: MessageModel {
        let category: FilterCore.Category
        let confidence: Double
        func predict(_ message: Message) -> (category: FilterCore.Category, confidence: Double)? {
            (category, confidence)
        }
    }

    private func classify(_ body: String, model category: FilterCore.Category, _ confidence: Double) -> FilterCore.Category {
        MessageFilter(model: StubModel(category: category, confidence: confidence))
            .classify(Message(sender: phone, body: body)).category
    }

    func testModelOnlyDecidesWhatRulesDoNot() {
        XCTAssertEqual(classify("Oi, tudo bem?", model: .promotion, 0.8), .promotion)
        XCTAssertEqual(classify("Seu código é 482913", model: .spam, 1), .important)
    }

    func testModelNeedsMoreConfidenceForSpam() {
        XCTAssertEqual(classify("Oi, tudo bem?", model: .spam, 0.9), .unknown)
        XCTAssertEqual(classify("Oi, tudo bem?", model: .spam, 0.97), .spam)
        XCTAssertEqual(classify("Oi, tudo bem?", model: .promotion, 0.5), .unknown)
    }
}
