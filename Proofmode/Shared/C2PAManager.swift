import C2PA
import CryptoKit
import OSLog
import Security
import SwiftASN1
import X509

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

    public func createKeychainSigner() async throws -> Signer {
        // Try to get existing certificate chain
        let certChainPEM = try await getOrCreateKeychainCertificate()
        let timeStampServer = Settings.shared.c2paTSAServer.isEmpty ? Constants.Signing.tsaUrl : Settings.shared.c2paTSAServer
        os_log("Creating keychain signer with tag: %{public}@", log: Logger.signing, type: .info, Constants.KeyChain.keyTag)

        return try Signer(
            algorithm: .es256,
            certificateChainPEM: certChainPEM,
            tsaURL: timeStampServer,
            keychainKeyTag: Constants.KeyChain.keyTag
        )
    }

    private func getOrCreateKeychainCertificate() async throws -> String {
        // Check if certificate chain already exists
        if let certChainString = KeyChain.shared.get(account: Constants.KeyChain.certChainTag) {
            os_log("Found existing certificate chain for keychain key", log: Logger.certificate, type: .info)
            return certChainString
        }

        // Certificate doesn't exist, create new one
        os_log("Creating new certificate chain for keychain key", log: Logger.certificate, type: .info)

        // First ensure the key exists or create it
        let privateKey = try ensureKeychainKey()

        guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
            throw C2PAManagerError.privateKeyExportFailed
        }

        let config = CertificateManager.CertificateConfig(
            commonName: "C2PA Keychain User", // TODO - change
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
        let success = KeyChain.shared.set(val: certChain, account: Constants.KeyChain.certChainTag)
        if !success {
            os_log(
                "Warning: Could not cache certificate chain: %d", log: Logger.certificate, type: .error)
        }

        return certChain
    }

    private func ensureKeychainKey() throws -> SecKey {
        // Try to get existing key
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: Constants.KeyChain.keyTag.data(using: .utf8)!,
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
                kSecAttrApplicationTag as String: Constants.KeyChain.keyTag.data(using: .utf8)!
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

    private func importPrivateKeyToKeychain(pemKey: String, keyTag: String) throws {
        // Import as EC private key
        let keyDict: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeyClass as String: kSecAttrKeyClassPrivate,
            kSecAttrKeySizeInBits as String: 256
        ]
        
        let privateKeyCK = try P256.Signing.PrivateKey(pemRepresentation: pemKey)
        let x963Data = privateKeyCK.x963Representation
        
        var error: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateWithData(x963Data as CFData, keyDict as CFDictionary, &error) else {
            if let error = error?.takeRetainedValue() {
                throw C2PAManagerError.keychainKeyCreationFailed("Failed to import key: \(error)")
            }
            throw C2PAManagerError.keychainKeyCreationFailed("Failed to import private key")
        }

        // Store in keychain
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: keyTag.data(using: .utf8)!,
            kSecValueRef as String: privateKey,
            kSecAttrIsPermanent as String: true
        ]

        // Delete any existing key
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: keyTag.data(using: .utf8)!
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        if addStatus != errSecSuccess {
            throw C2PAManagerError.keychainKeyCreationFailed("Failed to store key in keychain: \(addStatus)")
        }

        os_log("Successfully imported custom private key to keychain", log: Logger.signing, type: .info)
    }
    
    func getDocumentsDirectory() -> URL {
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.org.witness.proofmode.ios")
         ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func migrateC2PACertsToKeychain() throws -> Void {
        let documentsURL = getDocumentsDirectory()
        
        let certPath = documentsURL.appendingPathComponent("cr.cert")
        let keyPath = documentsURL.appendingPathComponent("cr.key")
        let parentCertPath = documentsURL.appendingPathComponent("crp.cert")
        let parentKeyPath = documentsURL.appendingPathComponent("crp.key")
        
        // If all the files exist
        let fm = FileManager.default
        
        if
            fm.fileExists(atPath: parentCertPath.path),
            fm.fileExists(atPath: parentKeyPath.path),
            let parentKeyData = try? Data(contentsOf: parentKeyPath),
            let parentKeyString = String(data: parentKeyData, encoding: .utf8),
            let parentCertData = try? Data(contentsOf: parentCertPath),
            let parentCertString = String(data: parentCertData, encoding: .utf8),
            fm.fileExists(atPath: certPath.path),
            fm.fileExists(atPath: keyPath.path),
            let keyData = try? Data(contentsOf: keyPath),
            let keyString = String(data: keyData, encoding: .utf8),
            let certData = try? Data(contentsOf: certPath),
            let certString = String(data: certData, encoding: .utf8)
        {
            let certPEM = "\(certString)\(parentCertString)"
            try importPrivateKeyToKeychain(pemKey: keyString, keyTag: Constants.KeyChain.keyTag)
            try importPrivateKeyToKeychain(pemKey: parentKeyString, keyTag: Constants.KeyChain.oldRootKeyTag)
            if KeyChain.shared.set(val: certPEM, account: Constants.KeyChain.certChainTag) {
                // All imported, we can delete the old files now
                try fm.removeItem(atPath: parentCertPath.path)
                try fm.removeItem(atPath: parentKeyPath.path)
                try fm.removeItem(atPath: certPath.path)
                try fm.removeItem(atPath: keyPath.path)
                
                // Default to use these instead of remote
                Settings.shared.c2paUseRemoteSigning = false
            }
        }
    }

    //    /**
//     Get the signing identity stored in settings, or default to the public key fingerprint.
//     */
//    private func getSigningIdentity() -> (email: String?, emailDisplay: String?, pgpFingerprint: String?, webLink: String?) {
//        var identity = Settings.shared.credentialsPrimary
//        if let i = identity {
//            identity = i.replacingOccurrences(of: "@", with: " at ").addingPercentEncoding(withAllowedCharacters: .alphanumerics)! + "@mailto:" + i.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
//        } else {
//            let pubKey = Proof.shared.publicKeyFingerprint() ?? ""
//            identity = "0x" + pubKey + "@https://keys.openpgp.org/search?q=" + pubKey
//        }
//        return (email: identity, emailDisplay: identity, pgpFingerprint: Proof.shared.publicKeyFingerprint(), nil)
//    }
    
    
    // MARK: - Remote Service Signer

    public func createRemoteSigner() async throws -> Signer {
        let remoteURL = Settings.shared.c2paRemoteSigningServer.isEmpty ? Constants.RemoteSigning.remoteSigningURL : Settings.shared.c2paRemoteSigningServer
        let bearerToken = Settings.shared.c2paRemoteSigningServerToken.isEmpty ? Constants.RemoteSigning.remoteBearerToken : Settings.shared.c2paRemoteSigningServerToken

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
