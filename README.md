# Filtro de SMS

App de iPhone que classifica SMS de números desconhecidos com a [extensão de filtro da Apple](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering). Tudo roda no aparelho, sem servidor.

| Categoria | Exemplos | Resposta ao iOS |
| --- | --- | --- |
| Importante | códigos de verificação, compras no cartão, Pix | `allow` |
| Transação | entregas, faturas, consultas | `transaction` |
| Promoção | ofertas, cupons, empréstimos | `promotion` |
| Spam | links falsos, golpes, apostas | `junk` |
| Sem filtro | nenhuma regra se aplica | `none` |

O app só classifica. Quem move a mensagem e decide se notifica é o iOS.

## Estrutura

- `FilterCore/`: regras e testes, sem dependência do iOS. `MessageModel` é o ponto de encaixe do futuro modelo Core ML, consultado só quando nenhuma regra decide.
- `MessageFilterExtension/`: a extensão que o iOS chama a cada SMS.
- `App/`: tela para testar uma mensagem e ver como ativar o filtro.

## Instalar no iPhone

1. Abra `SMSFilter.xcodeproj` no Xcode 16 ou mais novo.
2. Nos targets `SMSFilter` e `MessageFilterExtension`, escolha seu time em Signing & Capabilities.
3. Conecte o iPhone e rode o esquema `SMSFilter`.
4. No iOS 26, abra Mensagens, toque no botão de filtros e ative o filtro em Gerenciar Filtros > Filtro de Mensagens de Texto.

## Testes

```sh
swift test --package-path FilterCore
```

O repositório é público: use só textos inventados nos testes e nunca faça commit de SMS reais.
