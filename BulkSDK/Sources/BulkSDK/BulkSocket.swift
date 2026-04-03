import Foundation

/// Single persistent WebSocket connection to the Bulk exchange.
/// Handles ticker subscriptions, account streams, and order posting.
public actor BulkSocket {
    public static let shared = BulkSocket()

    private var ws: URLSessionWebSocketTask?
    private var session: URLSession?
    private var isConnected = false
    private var nextRequestId = 1

    private var orderContinuations: [Int: CheckedContinuation<WSPostResponse, any Error>] = [:]
    private var tickerHandler: (@Sendable (WSTicker) -> Void)?
    private var accountHandler: (@Sendable (WSAccountMessage) -> Void)?

    private var subscribedTopics: [[String: Any]] = []

    public init() {}

    public func getIsConnected() -> Bool { isConnected }

    // MARK: - Connection

    public func connect() {
        guard !isConnected else { return }
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        session = URLSession(configuration: config)
        let task = session!.webSocketTask(with: BulkConfig.wsURL)
        ws = task
        task.resume()
        isConnected = true
        receiveLoop()
    }

    public func disconnect() {
        ws?.cancel(with: .goingAway, reason: nil)
        ws = nil
        isConnected = false
        for (_, cont) in orderContinuations {
            cont.resume(throwing: BulkSocketError.disconnected)
        }
        orderContinuations.removeAll()
    }

    // MARK: - Subscriptions

    public func subscribeTickers(symbols: [String]) {
        let subs: [[String: Any]] = symbols.map { ["type": "ticker", "symbol": $0] }
        subscribedTopics.append(contentsOf: subs)
        sendJSON(["method": "subscribe", "subscription": subs])
    }

    public func subscribeAccount(pubkey: String) {
        let sub: [String: Any] = ["type": "account", "user": pubkey]
        subscribedTopics.append(sub)
        sendJSON(["method": "subscribe", "subscription": [sub]])
    }

    // MARK: - Handlers

    public func setTickerHandler(_ handler: @escaping @Sendable (WSTicker) -> Void) {
        tickerHandler = handler
    }

    public func setAccountHandler(_ handler: @escaping @Sendable (WSAccountMessage) -> Void) {
        accountHandler = handler
    }

    // MARK: - Order posting

    public func postOrder(payload: SignedTransaction) async throws -> WSPostResponse {
        let id = nextRequestId
        nextRequestId += 1

        let json = payload.toWSPayload(id: id)

        return try await withCheckedThrowingContinuation { continuation in
            orderContinuations[id] = continuation

            Task {
                sendJSON(json)

                try? await Task.sleep(for: .seconds(10))
                if let cont = orderContinuations.removeValue(forKey: id) {
                    cont.resume(throwing: BulkSocketError.timeout)
                }
            }
        }
    }

    // MARK: - Receive loop

    private func receiveLoop() {
        guard let ws else { return }
        ws.receive { [weak self] result in
            Task { [weak self] in
                switch result {
                case .success(let message):
                    await self?.handleMessage(message)
                    await self?.receiveLoop()
                case .failure:
                    await self?.handleDisconnect()
                }
            }
        }
    }

    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        guard case .string(let text) = message,
              let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String
        else { return }

        switch type {
        case "ticker":
            if let d = json["data"] as? [String: Any],
               let ticker = BulkJSONParser.parseTicker(d) {
                tickerHandler?(ticker)
            }

        case "account":
            if let d = json["data"] as? [String: Any],
               let msg = BulkJSONParser.parseAccountMessage(d) {
                accountHandler?(msg)
            }

        case "post":
            if let id = json["id"] as? Int,
               let d = json["data"] as? [String: Any],
               let response = BulkJSONParser.parsePostResponse(id: id, data: d),
               let cont = orderContinuations.removeValue(forKey: id) {
                cont.resume(returning: response)
            }

        case "subscriptionResponse":
            break

        default:
            break
        }
    }

    // MARK: - Reconnection

    private func handleDisconnect() {
        isConnected = false
        ws = nil

        Task {
            try? await Task.sleep(for: .seconds(2))
            connect()
            if !subscribedTopics.isEmpty {
                sendJSON(["method": "subscribe", "subscription": subscribedTopics])
            }
        }
    }

    // MARK: - Send

    private func sendJSON(_ dict: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let text = String(data: data, encoding: .utf8)
        else { return }
        ws?.send(.string(text)) { _ in }
    }
}

public enum BulkSocketError: Error, Sendable {
    case disconnected
    case timeout
    case invalidResponse
}
