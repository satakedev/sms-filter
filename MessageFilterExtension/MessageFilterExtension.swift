import FilterCore
import IdentityLookup

final class MessageFilterExtension: ILMessageFilterExtension {}

extension MessageFilterExtension: ILMessageFilterQueryHandling {
    func handle(
        _ queryRequest: ILMessageFilterQueryRequest,
        context: ILMessageFilterExtensionContext,
        completion: @escaping (ILMessageFilterQueryResponse) -> Void
    ) {
        let message = Message(sender: queryRequest.sender, body: queryRequest.messageBody ?? "")
        let response = ILMessageFilterQueryResponse()
        response.action = MessageFilter().classify(message).category.filterAction
        completion(response)
    }
}

private extension FilterCore.Category {
    var filterAction: ILMessageFilterAction {
        switch self {
        case .important: .allow
        case .transaction: .transaction
        case .promotion: .promotion
        case .spam: .junk
        case .unknown: .none
        }
    }
}
