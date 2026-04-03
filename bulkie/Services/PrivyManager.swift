import SwiftUI
import PrivySDK
import BulkSDK
import os.log

private let logger = Logger(subsystem: "com.bulkie.app", category: "PrivyManager")

enum PrivyAuthState: Sendable {
    case notReady
    case unauthenticated
    case authenticated
}

/// Singleton managing Privy authentication and the embedded Solana wallet.
@MainActor
final class PrivyManager: ObservableObject {
    static let shared = PrivyManager()

    @Published private(set) var authState: PrivyAuthState = .notReady
    @Published private(set) var walletAddress: String?
    @Published private(set) var isBootstrapping = false
    @Published private(set) var bootError: String?
    private(set) var isBootstrapped = false

    private var _privy: Privy?
    private var currentUser: PrivyUser?
    private var solanaWallet: EmbeddedSolanaWallet?

    private init() {}

    private var privy: Privy {
        if let existing = _privy { return existing }
        logger.info("Initializing Privy SDK...")
        let config = PrivyConfig(
            appId: BulkConfig.privyAppId,
            appClientId: BulkConfig.privyClientId
        )
        let instance = PrivySdk.initialize(config: config)
        _privy = instance
        logger.info("Privy SDK initialized")
        return instance
    }

    // MARK: - Auth check

    func checkAuth() async {
        logger.info("checkAuth: starting")
        let sdk = privy

        let state = await withTaskGroup(of: AuthState.self, returning: AuthState.self) { group in
            group.addTask { await sdk.getAuthState() }
            group.addTask {
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                return .unauthenticated
            }
            let first = await group.next() ?? .unauthenticated
            group.cancelAll()
            return first
        }

        logger.info("checkAuth: resolved to \(String(describing: state))")

        switch state {
        case .authenticated(let user):
            logger.info("checkAuth: authenticated")
            currentUser = user
            authState = .authenticated
            if !isBootstrapped {
                await runPostLoginBootstrap()
            }
        case .unauthenticated:
            logger.info("checkAuth: unauthenticated, showing login")
            authState = .unauthenticated
        default:
            logger.warning("checkAuth: unexpected state, falling back to unauthenticated")
            authState = .unauthenticated
        }
    }

    // MARK: - Email OTP

    func sendEmailCode(to email: String) async throws {
        logger.info("sendEmailCode: sending to \(email)")
        try await privy.email.sendCode(to: email)
        logger.info("sendEmailCode: sent successfully")
    }

    func loginWithCode(_ code: String, sentTo email: String) async throws {
        logger.info("loginWithCode: verifying OTP for \(email)")
        let user = try await privy.email.loginWithCode(code, sentTo: email)
        logger.info("loginWithCode: authenticated, ensuring wallet")
        currentUser = user
        authState = .authenticated
        try await ensureSolanaWallet()
    }

    // MARK: - Passkey

    func loginWithPasskey() async throws {
        logger.info("loginWithPasskey: starting")
        let rp = BulkConfig.passkeyRelyingParty
        let user: PrivyUser
        do {
            user = try await privy.passkey.login(relyingParty: rp)
            logger.info("loginWithPasskey: logged in with existing passkey")
        } catch {
            logger.info("loginWithPasskey: login failed, trying signup: \(error)")
            user = try await privy.passkey.signup(
                relyingParty: rp,
                displayName: "bulkie"
            )
            logger.info("loginWithPasskey: signed up with new passkey")
        }
        currentUser = user
        authState = .authenticated
        try await ensureSolanaWallet()
    }

    // MARK: - Wallet

    @discardableResult
    func ensureSolanaWallet() async throws -> EmbeddedSolanaWallet {
        if let existing = solanaWallet {
            return existing
        }

        guard let user = currentUser else {
            throw PrivyManagerError.noWallet
        }

        let wallets = user.embeddedSolanaWallets
        if let first = wallets.first {
            solanaWallet = first
            walletAddress = first.address
            return first
        }

        let created = try await user.createSolanaWallet()
        solanaWallet = created
        walletAddress = created.address
        return created
    }

    func signMessage(_ messageBytes: Data) async throws -> Data {
        guard let wallet = solanaWallet else {
            throw PrivyManagerError.noWallet
        }
        let base64Input = messageBytes.base64EncodedString()
        let signatureBase64 = try await wallet.provider.signMessage(message: base64Input)
        guard let sigData = Data(base64Encoded: signatureBase64) else {
            throw PrivyManagerError.invalidSignature
        }
        return sigData
    }

    // MARK: - Logout

    func logout() {
        currentUser?.logout()
        authState = .unauthenticated
        walletAddress = nil
        solanaWallet = nil
        currentUser = nil
        isBootstrapped = false
    }

    // MARK: - Post-login bootstrap

    func runPostLoginBootstrap() async {
        guard !isBootstrapped else {
            logger.info("bootstrap: already completed, skipping")
            return
        }
        isBootstrapping = true
        bootError = nil

        do {
            let wallet = try await ensureSolanaWallet()
            let address = wallet.address
            logger.info("bootstrap: wallet \(address)")

            let socketConnected = await BulkSocket.shared.getIsConnected()
            if !socketConnected {
                await BulkSocket.shared.connect()
                await BulkSocket.shared.subscribeAccount(pubkey: address)
                await BulkSocket.shared.subscribeTickers(symbols: BulkConfig.allSymbols)
                logger.info("bootstrap: WS connected & subscribed")
            } else {
                logger.info("bootstrap: WS already connected, skipping")
            }

            await BulkOrderSocket.shared.ensureConnected()
            logger.info("bootstrap: order WS connected")

            AccountStore.shared.startListening()
            MarketDataStore.shared.startListening()

            let account = try await BulkAPI.getFullAccount(pubkey: address)
            logger.info("bootstrap: USDC balance = \(account.usdcBalance)")

            if account.usdcBalance == 0 {
                logger.info("bootstrap: requesting faucet")
                let faucetPayload = try await SigningService.signFaucetAction(user: address)
                try await BulkAPI.postAction(payload: faucetPayload)
                logger.info("bootstrap: faucet succeeded")
            }

            logger.info("bootstrap: complete")

            isBootstrapped = true
            isBootstrapping = false
        } catch {
            logger.error("bootstrap failed: \(error)")
            bootError = error.localizedDescription
            isBootstrapping = false
        }
    }
}

enum PrivyManagerError: Error, Sendable {
    case noWallet
    case invalidSignature
}
