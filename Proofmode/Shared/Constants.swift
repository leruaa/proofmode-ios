import Foundation

enum Constants {
    enum KeyChain {
        static let keyTag = "proofmode"
        static let oldRootKeyTag = "proofmode-root"
        static let certChainTag = "proofmode.certchain"
    }
    
    enum RemoteSigning {
        static let remoteSigningURL = "https://air.tiger-agama.ts.net"
        static let remoteBearerToken = "test-bearer-token-12345"
    }
    
    enum Signing {
        static let tsaUrl = "http://timestamp.digicert.com"
    }
    
    enum DigitalSourceType {
        static let camera = "http://cv.iptc.org/newscodes/digitalsourcetype/digitalCapture"
    }
    
    enum SettingsKey {
        static let onboarded = "onboarded"
        static let backgroundModeIsOn = "isOn"
        static let notarization = "autoNotarize"
        static let location = "trackLocation"
        static let phone = "trackDeviceId"
        static let network = "trackMobileNetwork"
        static let appIntegrityKey = "appIntegrityKey"
        static let c2paEnabled = "addCR"
        static let c2paBlockAI = "blockAI"
        static let c2paUseRemoteSigning = "c2paUseRemoteSigning"
        static let c2paRemoteSigningServer = "c2paRemoteSigningServer"
        static let c2paRemoteSigningServerToken = "c2paRemoteSigningServerToken"
        static let c2paTSAServer = "c2paTSAServer"
    }
    
    enum SettingsDefault {
        static let notarization = true
        static let location = false
        static let phone = true
        static let network = true
        static let c2paEnabled = true
        static let c2paBlockAI = true
        static let c2paUseRemoteSigning = true
    }
}
