import FilterCore
import SwiftUI

struct ContentView: View {
    @State private var sender = ""
    @State private var text = ""

    private var result: Classification? {
        guard !text.isEmpty else { return nil }
        return MessageFilter().classify(Message(sender: sender.isEmpty ? nil : sender, body: text))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Remetente (opcional)", text: $sender)
                        .autocorrectionDisabled()
                    TextField("Cole o texto do SMS", text: $text, axis: .vertical)
                        .lineLimit(3...8)
                    if let result {
                        VStack(alignment: .leading, spacing: 4) {
                            Label(result.category.title, systemImage: result.category.symbol)
                                .font(.headline)
                            Text(result.reason)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Testar uma mensagem")
                } footer: {
                    Text("O texto é analisado no iPhone e não é salvo nem enviado.")
                }

                Section {
                    Text("1. Abra o app Mensagens e toque no botão de filtros.")
                    Text("2. Entre em Gerenciar Filtros e depois em Filtro de Mensagens de Texto.")
                    Text("3. Ative o filtro e escolha Filtro de SMS.")
                } header: {
                    Text("Ativar o filtro no iOS 26")
                } footer: {
                    Text("Para escolher o que notifica, abra Ajustes > Apps > Mensagens > Remetentes Desconhecidos. Só SMS e MMS de quem não está nos seus contatos passam pelo filtro.")
                }
            }
            .navigationTitle("Filtro de SMS")
        }
    }
}

private extension FilterCore.Category {
    var title: String {
        switch self {
        case .important: "Importante"
        case .transaction: "Transação"
        case .promotion: "Promoção"
        case .spam: "Spam"
        case .unknown: "Sem filtro"
        }
    }

    var symbol: String {
        switch self {
        case .important: "bell.badge"
        case .transaction: "shippingbox"
        case .promotion: "tag"
        case .spam: "xmark.bin"
        case .unknown: "questionmark.circle"
        }
    }
}

#Preview {
    ContentView()
}
