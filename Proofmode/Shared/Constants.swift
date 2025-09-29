import Foundation

enum Constants {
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
}
