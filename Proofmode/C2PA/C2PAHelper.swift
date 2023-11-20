//
//  C2PAHelper.swift
//  Proofmode
//
//  Created by N-Pex on 2023-11-17.
//

import SimpleC2PA
import Foundation
import CryptoKit
import LibProofMode

open class C2PAHelper: NSObject {
    public static let shared = C2PAHelper()
    
    func getDocumentsDirectory() -> URL {
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.org.witness.proofmode.ios")
         ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    private func ensureCertExists() -> (keyPath: String, certPath: String) {
        let documentsURL = getDocumentsDirectory()
        let certPath = documentsURL.appendingPathComponent("c2pa_cert.pem").path
        let keyPath = documentsURL.appendingPathComponent("c2pa_key.priv").path
        
        if !FileManager.default.fileExists(atPath: certPath) || !FileManager.default.fileExists(atPath: keyPath) {
            generateCert(fingerprint: "xyz", certPath: certPath, certKeyPath: keyPath)
        }
        return (keyPath: keyPath, certPath: certPath)
    }
    
    /**
     Get the signing identity stored in settings, or default to the public key fingerprint.
     */
    private func getSigningIdentity() -> String {
        var identity = Settings.shared.credentialsPrimary
        if let i = identity {
            identity = i.replacingOccurrences(of: "@", with: " at ").addingPercentEncoding(withAllowedCharacters: .alphanumerics)! + "@mailto:" + i.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        } else {
            let pubKey = Proof.shared.publicKeyFingerprint() ?? ""
            identity = "0x" + pubKey + "@https://keys.openpgp.org/search?q=" + pubKey
        }
        return identity ?? ""
    }
    
    public func signCreatedData(data: Data, filename: String) -> Data {
        let (keyPath, certPath) = ensureCertExists()
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let imagePath = tempDirectoryURL.appendingPathComponent(filename)
        let outputPath = imagePath.deletingPathExtension().deletingLastPathComponent().appendingPathComponent(imagePath.deletingPathExtension().lastPathComponent + "_c2pa", isDirectory: false).appendingPathExtension(imagePath.pathExtension)
        let fingerprint = sha256(data: data)?.lowercased() ?? ""
        let signingIdentity = C2PAHelper.shared.getSigningIdentity()
        do {
            try? FileManager.default.removeItem(at: outputPath)
            try data.write(to: imagePath, options: [.atomic])
            addAssert(certPath: certPath, certKey: keyPath, isCapture: true, imagePath: imagePath.path, identity: signingIdentity, fingerprint: fingerprint, allowMachineLearning: !Settings.shared.optionBlockAI, outputPath: outputPath.path)
            let output = try? Data(contentsOf: outputPath, options: [.uncached])
            return output ?? data
        } catch {}
        return data
    }

    public func signCreatedUrl(url: URL, filename: String) -> URL {
        let (keyPath, certPath) = ensureCertExists()
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let inputPath = tempDirectoryURL.appendingPathComponent(filename)
        let outputPath = inputPath.deletingPathExtension().deletingLastPathComponent().appendingPathComponent(inputPath.deletingPathExtension().lastPathComponent + "_c2pa", isDirectory: false).appendingPathExtension(inputPath.pathExtension)
        let fingerprint = Proof.shared.publicKeyFingerprint() ?? ""
        let signingIdentity = C2PAHelper.shared.getSigningIdentity()
        do {
            try? FileManager.default.removeItem(at: outputPath)
            try FileManager.default.moveItem(at: url, to: inputPath)
            addAssert(certPath: certPath, certKey: keyPath, isCapture: true, imagePath: inputPath.path, identity: signingIdentity, fingerprint: fingerprint, allowMachineLearning: !Settings.shared.optionBlockAI, outputPath: outputPath.path)
            return outputPath
        } catch {}
        return url
    }
    
    private func sha256(data: Data?) -> String? {
        guard let data = data else { return nil }
        return SHA256.hash(data: data).hexStr
    }
    
}

fileprivate extension Digest {
    var bytes: [UInt8] { Array(makeIterator()) }
    var data: Data { Data(bytes) }
    
    var hexStr: String {
        bytes.map { String(format: "%02X", $0) }.joined()
    }
}
