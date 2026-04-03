import Foundation

/// Dedicated WebSocket for order posting only.
/// Separate from the ticker/account socket to avoid head-of-line blocking
/// and reduce latency on trade execution.
public actor BulkOrderSocket {
    public static let shared = BulkOrderSocket()

    private var ws: URLSessionWebSocketTask?
    private var session: URLSession?
    private var isConnected = false
    private var nextRequestId = 100_000
    private var orderContinuations: [Int: CheckedContinuation<WSPostResponse, any Error>] = [:]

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

    public func ensureConnected() {
        if !isConnected { connect() }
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

    // MARK: - Order posting

    public func postOrder(payload: SignedTransaction) async throws -> WSPostResponse {
        ensureConnected()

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

        if type == "post" {
            if let id = json["id"] as? Int,
               let d = json["data"] as? [String: Any],
               let response = BulkJSONParser.parsePostResponse(id: id, data: d),
               let cont = orderContinuations.removeValue(forKey: id) {
                cont.resume(returning: response)
            }
        }
    }

    private func handleDisconnect() {
        isConnected = false
        ws = nil

        Task {
            try? await Task.sleep(for: .seconds(1))
            connect()
        }
    }

    private func sendJSON(_ dict: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let text = String(data: data, encoding: .utf8)
        else { return }
        ws?.send(.string(text)) { _ in }
    }
}
