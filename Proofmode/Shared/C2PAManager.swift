import C2PA
import OSLog

enum Logger {
    private static let subsystem = "org.witness.proofmode.ios"
    static let signing = OSLog(subsystem: subsystem, category: "signing")
    static let certificate = OSLog(subsystem: subsystem, category: "certificate")
}


@MainActor
final class C2PAManager: ObservableObject {
    static let shared = C2PAManager()

    @Published var isProcessing = false
    @Published var lastError: String?

    var defaultCertificateData: Data?
    var defaultPrivateKeyData: Data?

    private init() {
    }

    // MARK: - Keychain Signer

    public func createKeychainSigner(keyTag: String) async throws -> Signer {
        let certChainKey = keyTag + ".certchain"

        // Try to get existing certificate chain
        let certChainPEM = try await getOrCreateKeychainCertificate(keyTag: keyTag, certChainKey: certChainKey)

        os_log("Creating keychain signer with tag: %{public}@", log: Logger.signing, type: .info, keyTag)

        return try Signer(
            algorithm: .es256,
            certificateChainPEM: certChainPEM,
            tsaURL: Constants.Signing.tsaUrl,
            keychainKeyTag: keyTag
        )
    }

    private func getOrCreateKeychainCertificate(keyTag: String, certChainKey: String) async throws -> String {
        // Check if certificate chain already exists
        let certQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: certChainKey,
            kSecReturnData as String: true
        ]

        var certItem: CFTypeRef?
        let certStatus = SecItemCopyMatching(certQuery as CFDictionary, &certItem)

        if certStatus == errSecSuccess,
            let certData = certItem as? Data,
            let certString = String(data: certData, encoding: .utf8)
        {
            os_log("Found existing certificate chain for keychain key", log: Logger.certificate, type: .info)
            return certString
        }

        // Certificate doesn't exist, create new one
        os_log("Creating new certificate chain for keychain key", log: Logger.certificate, type: .info)

        // First ensure the key exists or create it
        let privateKey = try ensureKeychainKey(tag: keyTag)

        guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
            throw C2PAManagerError.privateKeyExportFailed
        }

        let config = CertificateManager.CertificateConfig(
            commonName: "C2PA Keychain User",
            organization: "C2PA Example",
            organizationalUnit: "Mobile",
            country: "US",
            state: "CA",
            locality: "San Francisco",
            emailAddress: "keychain@example.com"
        )

        let certChain = try CertificateManager.createSelfSignedCertificateChain(
            for: publicKey,
            config: config
        )

        // Save certificate chain for future use
        let certChainData = certChain.data(using: .utf8)!
        let saveQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: certChainKey,
            kSecValueData as String: certChainData
        ]

        SecItemDelete(saveQuery as CFDictionary)
        let saveStatus = SecItemAdd(saveQuery as CFDictionary, nil)

        if saveStatus != errSecSuccess {
            os_log(
                "Warning: Could not cache certificate chain: %d", log: Logger.certificate,
                type: .error, saveStatus)
        }

        return certChain
    }

    private func ensureKeychainKey(tag: String) throws -> SecKey {
        // Try to get existing key
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: tag.data(using: .utf8)!,
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecReturnRef as String: true
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecSuccess, let key = item as! SecKey? {
            os_log("Found existing keychain key", log: Logger.signing, type: .info)
            return key
        }

        // Create new key
        os_log("Creating new keychain key", log: Logger.signing, type: .info)

        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeySizeInBits as String: 256,
            kSecPrivateKeyAttrs as String: [
                kSecAttrIsPermanent as String: true,
                kSecAttrApplicationTag as String: tag.data(using: .utf8)!
            ]
        ]

        var error: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error) else {
            if let error = error?.takeRetainedValue() {
                throw C2PAManagerError.keychainKeyCreationFailed(error.localizedDescription)
            }
            throw C2PAManagerError.keychainKeyCreationFailed("Unknown error")
        }

        return privateKey
    }

    // MARK: - Remote Service Signer

    public func createRemoteSigner() async throws -> Signer {
        let remoteURL = Constants.RemoteSigning.remoteSigningURL
        let bearerToken = Constants.RemoteSigning.remoteBearerToken

        guard !remoteURL.isEmpty else {
            throw C2PAManagerError.remoteSigningNotConfigured
        }

        // Construct the full configuration URL if not already a full path
        let configurationURL: String
        if remoteURL.contains("/api/v1/c2pa/configuration") {
            configurationURL = remoteURL
        } else {
            configurationURL = "\(remoteURL.trimmingCharacters(in: .init(charactersIn: "/")))/api/v1/c2pa/configuration"
        }

        os_log(
            "Creating remote service signer with configuration URL: %{public}@", log: Logger.signing, type: .info,
            configurationURL)

        // Use the new WebServiceSigner with configuration URL
        let webServiceSigner = WebServiceSigner(configurationURL: configurationURL, bearerToken: bearerToken)

        os_log("Fetching configuration and creating signer from remote service", log: Logger.signing, type: .info)

        do {
            let signer = try await webServiceSigner.createSigner()
            os_log("Successfully created remote service signer", log: Logger.signing, type: .info)
            return signer
        } catch {
            os_log(
                "Failed to create remote signer: %{public}@", log: Logger.signing, type: .error,
                error.localizedDescription)
            throw C2PAManagerError.remoteServiceError(error.localizedDescription)
        }
    }

}
//
//// MARK: - Error Definition
//
enum C2PAManagerError: LocalizedError {
    case imageConversionFailed
    case certificatesNotAvailable
    case invalidCertificateFormat

    case keychainKeyNotFound(String)
    case invalidCertificateChain
    case privateKeyExportFailed
    case secureEnclaveNotSupported
    case customCertificatesNotFound
    case remoteSigningNotConfigured
    case invalidRemoteURL
    case remoteCertificateFetchFailed
    case remoteServiceError(String)
    case manifestCreationFailed
    case keychainKeyCreationFailed(String)
    case secureEnclaveKeyNotFound
    case customError(String)
    case invalidURL
    case signingFailed(String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "Failed to convert image to JPEG"
        case .certificatesNotAvailable:
            return "Default certificates not available"
        case .invalidCertificateFormat:
            return "Invalid certificate or key format"
        case .keychainKeyNotFound(let tag):
            return "Key not found in keychain for tag: \(tag)"
        case .invalidCertificateChain:
            return "Invalid certificate chain format"
        case .privateKeyExportFailed:
            return "Could not export private key"
        case .secureEnclaveNotSupported:
            return "Secure Enclave is not supported on this device"
        case .customCertificatesNotFound:
            return "Custom certificates not found in keychain. Please upload certificates in Settings."
        case .remoteSigningNotConfigured:
            return "Remote signing URL and bearer token not configured. Please configure in Settings."
        case .invalidRemoteURL:
            return "Invalid remote signing URL"
        case .remoteCertificateFetchFailed:
            return "Failed to get certificate from remote service"
        case .remoteServiceError(let error):
            return "Remote service error: \(error)"
        case .manifestCreationFailed:
            return "Failed to create C2PA manifest"
        case .keychainKeyCreationFailed(let reason):
            return "Failed to create keychain key: \(reason)"
        case .secureEnclaveKeyNotFound:
            return "Secure Enclave key not found"
        case .customError(let message):
            return message
        case .invalidURL:
            return "Invalid URL"
        case .signingFailed(let message):
            return "Signing failed: \(message)"
        case .networkError(let message):
            return "Network error: \(message)"
        }
    }
}
