//
//  Proofmode.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-22.
//

import Foundation
import CryptoKit
import ObjectivePGP
import Photos

// CryptoKit.Digest utils
extension Digest {
    var bytes: [UInt8] { Array(makeIterator()) }
    var data: Data { Data(bytes) }
    
    var hexStr: String {
        bytes.map { String(format: "%02X", $0) }.joined()
    }
}

class MediaItemOperationQueue: OperationQueue {
    private var processingMediaItems: [MediaItem] = []
    
    private func processSync(mediaItem: MediaItem) -> MediaItem {
        if let existingMediaItem = processingMediaItems.first(where: { mediaItemInQueue in
            mediaItemInQueue.uniqueIdentifier == mediaItem.uniqueIdentifier
        }) {
            return existingMediaItem
        }
        processingMediaItems.append(mediaItem)
        let op = MediaItemProcessingOperation(mediaItem: mediaItem)
        op.completionBlock = {
            DispatchQueue.main.sync {
                self.processingMediaItems.removeAll { mediaItemInQueue in
                    mediaItemInQueue.uniqueIdentifier == mediaItem.uniqueIdentifier
                }
            }
        }
        self.addOperation(op)
        mediaItem.isGeneratingProof = true // Techincally not yet, but we are queued now, and want UI to show "generating proof..."
        return mediaItem
    }
    
    public func process(mediaItem: MediaItem) -> MediaItem {
        if Thread.isMainThread {
            return processSync(mediaItem: mediaItem)
        }
        return DispatchQueue.main.sync {
            return processSync(mediaItem: mediaItem)
        }
    }
}

class ProofCollection: NSObject, Encodable {
    // Like an ordered dict
    var keys:[String] = []
    var values:[String?] = []
    
    subscript(key: String) -> String? {
        get {
            if let idx = keys.firstIndex(of: key) {
                return values[idx]
            }
            return nil;
        }
        set(newValue) {
            if let idx = keys.firstIndex(of: key) {
                values[idx] = newValue
            } else {
                keys.append(key)
                values.append(newValue)
            }
        }
    }
    
    private struct DynamicCodingKeys: CodingKey {
        
        var stringValue: String
        init?(stringValue: String) {
            self.stringValue = stringValue
        }
        
        var intValue: Int?
        init?(intValue: Int) {
            self.intValue = nil
            self.stringValue = ""
        }
    }
    
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: DynamicCodingKeys.self)
        for i in 0..<keys.count {
            let key = keys[i]
            let val = values[i] ?? ""
            try? container.encode(val as String, forKey: DynamicCodingKeys(stringValue: key)!)
        }
    }
}

class Proof: NSObject {
    static let shared = Proof()
    
    private var pgpKey:Key?
    
    lazy var processingQueue: MediaItemOperationQueue = {
        var queue = MediaItemOperationQueue()
        queue.name = "Proof processing queue"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    
    override init() {
        super.init()
        do {
            let s = try String(contentsOf: documentPath("pkr.asc"), encoding: .ascii)
            let privateKey = try Armor.readArmored(s)
            pgpKey = try ObjectivePGP.readKeys(from: privateKey).first
        } catch {
            //print(error.localizedDescription)
        }
        
        if pgpKey == nil {
            // Generate new
            let key = KeyGenerator().generate(for: "noone@proofmode.witness.org", passphrase: "password")
            let kr = Keyring()
            kr.import(keys: [key])
            
            do {
                //try kr.export().write(to: documentPath("key.bin"))
                try Armor.armored(key.export(keyType: .public), as: .publicKey).write(to: documentPath("pub.asc"), atomically: true, encoding: .ascii)
                try Armor.armored(key.export(keyType: .secret), as: .secretKey).write(to: documentPath("pkr.asc"), atomically: true, encoding: .ascii)
            } catch {
                //print(error.localizedDescription)
            }
            pgpKey = key
        }
    }
    
    func publicKeyFingerprint() -> String? {
        do {
            let s = try String(contentsOf: documentPath("pub.asc"), encoding: .ascii)
            let publicKey = try Armor.readArmored(s)
            let pubKey = try ObjectivePGP.readKeys(from: publicKey).first
            if let data = pubKey?.publicKey?.fingerprint.keyData, let hexString = sha256(data: data) {
                return String(hexString.suffix(16))
            }
        } catch {
            //print(error.localizedDescription)
        }
        return nil
    }
    
    
    func getPublicKeyString() -> String? {
        var retVal:String? = nil
        do {
            retVal = try String(contentsOf: documentPath("pub.asc"), encoding: .ascii)
        } catch {
            //print(error.localizedDescription)
        }
        return retVal
    }
    
    func getProof(for mediaItem: MediaItem, with data: Data?, force: Bool) -> String? {
        guard
            let pgpKey = pgpKey,
            let data = data,
            let hash = sha256(data: data)?.lowercased(),
            let signatureFileUrl = documentPath(hash: hash, fileName: hash + ".asc", create: true),
            let proofFileUrl = documentPath(hash: hash, fileName: hash + ".proof.csv", create: true),
            let proofSignatureFileUrl = documentPath(hash: hash, fileName: hash + ".proof.csv.asc", create: true),
            let proofJsonFileUrl = documentPath(hash: hash, fileName: hash + ".proof.json", create: true),
            let proofJsonSignatureFileUrl = documentPath(hash: hash, fileName: hash + ".proof.json.asc", create: true)
        else { return nil }
        
        // Already has proof?
        if !force && FileManager.default.fileExists(atPath: signatureFileUrl.path) {
            return hash
        }
        
        let writeHeaders = !FileManager.default.fileExists(atPath: proofFileUrl.path)
        
        let showDeviceIds = Settings.shared.optionPhone
        let showLocation = Settings.shared.optionLocation
        let autoNotarize = Settings.shared.optionNotary
        let showMobileNetwork = Settings.shared.optionNetwork
        print("Building proof \(showDeviceIds) \(showLocation) \(autoNotarize) \(showMobileNetwork)")
        
        do {
            // Sign the media file (data)
            let signature = try ObjectivePGP.sign(data, detached: true, using: [pgpKey], passphraseForKey: { (key) -> String? in
                return "password"
            })
            let armoredSignature = Armor.armored(signature, as: .signature)
            try armoredSignature.write(to: signatureFileUrl, atomically: true, encoding: .utf8)
        } catch {
            print(error.localizedDescription)
        }
        
        do {
            // Build proof CSV File
            let proof = buildProof(mediaItem: mediaItem, shaHash: hash, writeHeaders: false, showDeviceIds: showDeviceIds, showLocation: showLocation, showMobileNetwork: showMobileNetwork)
            
            let notarizationGroup = DispatchGroup()
            
            // Notarize
            if autoNotarize {
                notarizationGroup.enter()
                let openTimestampNotarization = OpenTimestampsNotarizationProvider()
                openTimestampNotarization.notarize(hash: hash, media: data) { hash, result in
                    if let url = self.documentPath(hash: hash, fileName: hash + ".ots", create: true) {
                        if let outputData = Data(base64Encoded: result) {
                            try? outputData.write(to: url, options: [.atomic])
                        }
                    }
                    notarizationGroup.leave()
                } failure: { errCode, message in
                    print("Error, failed OpenTimestamps notarization: \(message)")
                    notarizationGroup.leave()
                }
                
                if Settings.shared.appIntegrityKey != nil {
                    notarizationGroup.enter()
                    let deviceCheckNotarization = DeviceCheckNotarizationProvider()
                    deviceCheckNotarization.notarize(hash: hash, media: data) { hash, result in
                        if let url = self.documentPath(hash: hash, fileName: hash + ".devicecheck", create: true) {
                            if let outputData = Data(base64Encoded: result) {
                                try? outputData.write(to: url, options: [.atomic])
                            }
                        }
                        notarizationGroup.leave()
                    } failure: { errCode, message in
                        print("Error, failed DeviceCheck notarization: \(message)")
                        notarizationGroup.leave()
                    }
                }
            }
            
            _ = notarizationGroup.wait(timeout: .now().advanced(by: .seconds(30)))
            
            // Save CSV
            var result = String("")
            if writeHeaders {
                for key in proof.keys {
                    result.append(key)
                    result.append(",")
                }
                result.append("\n")
            }
            for key in proof.keys {
                let val:String = proof[key] ?? ""
                // No commas allowed in CSV values
                result.append(val.replacingOccurrences(of: ",", with: " "))
                result.append(",")
            }
            result.append("\n")
            try result.write(to: proofFileUrl, atomically: true, encoding: .utf8)
            
            // Save JSON
            let encoder = JSONEncoder()
            if let jsonData = try? encoder.encode(proof), let jsonString = String(data: jsonData, encoding: .utf8) {
                try jsonString.write(to: proofJsonFileUrl, atomically: true, encoding: String.Encoding.utf8)
            }
            
            // Sign the proof file
            var data = try Data(contentsOf: proofFileUrl)
            var signature = try ObjectivePGP.sign(data, detached: true, using: [pgpKey], passphraseForKey: { (key) -> String? in
                return "password"
            })
            var armoredSignature = Armor.armored(signature, as: .signature)
            try armoredSignature.write(to: proofSignatureFileUrl, atomically: true, encoding: .utf8)
            
            // Sign JSON proof file
            data = try Data(contentsOf: proofJsonFileUrl)
            signature = try ObjectivePGP.sign(data, detached: true, using: [pgpKey], passphraseForKey: { (key) -> String? in
                return "password"
            })
            armoredSignature = Armor.armored(signature, as: .signature)
            try armoredSignature.write(to: proofJsonSignatureFileUrl, atomically: true, encoding: .utf8)
        } catch {
            print(error.localizedDescription)
        }
        
        return hash
    }
    
    private func buildProof(mediaItem:MediaItem, shaHash:String, writeHeaders:Bool, showDeviceIds:Bool, showLocation:Bool, showMobileNetwork:Bool) -> ProofCollection {
        let proof:ProofCollection = ProofCollection()
        
        let queue = OperationQueue()
        queue.name = "Proof gathering queue"
        queue.maxConcurrentOperationCount = 1
        
        
        if let filePath = mediaItem.fileName {
            proof["File Path"] = filePath
        }
        proof["File Hash SHA256"] = shaHash
        if let modified = mediaItem.modified {
            proof["File Modified"] = modified
        }
        proof["Proof Generated"] = Util.fullDateFormatter.string(from: Date())
        
        if showDeviceIds {
            proof["DeviceID"] = DeviceInfo.getDeviceId()
            // Instead of "Wifi MAC address", which can't be gotten on iOS.
            proof["DeviceID Vendor"] = DeviceInfo.getVendorIdentifier()
        }
        
        proof["IPv4"] = DeviceInfo.getDeviceInfo(device: .DEVICE_IP_ADDRESS_IPV4)
        proof["IPv6"] = DeviceInfo.getDeviceInfo(device: .DEVICE_IP_ADDRESS_IPV6)
        
        proof["DataType"] = DeviceInfo.getDeviceInfo(device: .DEVICE_DATA_TYPE)
        proof["Network"] = DeviceInfo.getDeviceInfo(device: .DEVICE_NETWORK)
        
        proof["NetworkType"] = DeviceInfo.getDeviceInfo(device: .DEVICE_NETWORK_TYPE)
        proof["Hardware"] = DeviceInfo.getDeviceInfo(device: .DEVICE_HARDWARE_MODEL)
        proof["Manufacturer"] = "Apple"
        proof["ScreenSize"] = DeviceInfo.getDeviceInfo(device: .DEVICE_SCREEN_SIZE)
        
        proof["Language"] = DeviceInfo.getDeviceInfo(device: .DEVICE_LANGUAGE)
        proof["Locale"] = DeviceInfo.getDeviceInfo(device: .DEVICE_LOCALE)
        
        if showLocation {
            let op = BlockOperation {
                let location = LocationManager.getLocation()
                if let location = location {
                    proof["Location.Latitude"] = "\(location.coordinate.latitude)"
                    proof["Location.Longitude"] = "\(location.coordinate.longitude)"
                    // TODO - Not sure what to send
                    proof["Location.Provider"] = "\(location.description)"
                    // TODO - Android just has one accuracy value
                    proof["Location.Accuracy"] = "\(location.horizontalAccuracy),\(location.verticalAccuracy)"
                    proof["Location.Altitude"] = "\(location.altitude)"
                    proof["Location.Bearing"] = "\(location.course)"
                    proof["Location.Speed"] = "\(location.speed)"
                    proof["Location.Time"] = "\(location.timestamp.timeIntervalSince1970 * 1000)"
                } else {
                    proof["Location.Latitude"] = ""
                    proof["Location.Longitude"] = ""
                    proof["Location.Provider"] = "none"
                    proof["Location.Accuracy"] = ""
                    proof["Location.Altitude"] = ""
                    proof["Location.Bearing"] = ""
                    proof["Location.Speed"] = ""
                    proof["Location.Time"] = ""
                }
            }
            queue.addOperation(op)
        } else {
            proof["Location.Latitude"] = ""
            proof["Location.Longitude"] = ""
            proof["Location.Provider"] = "none"
            proof["Location.Accuracy"] = ""
            proof["Location.Altitude"] = ""
            proof["Location.Bearing"] = ""
            proof["Location.Speed"] = ""
            proof["Location.Time"] = ""
        }
        
        if showMobileNetwork {
            proof["CellInfo"] = DeviceInfo.getDeviceInfo(device: .DEVICE_CELL_INFO)
        } else {
            proof["CellInfo"] = "none"
        }
        
        queue.waitUntilAllOperationsAreFinished()
        
        return proof
    }
    
    func sha256(file:String?) -> String? {
        guard let file = file, FileManager.default.fileExists(atPath: file),
              let data = FileManager.default.contents(atPath: file) else { return nil }
        return SHA256.hash(data: data).hexStr
    }
    
    func sha256(data:Data?) -> String? {
        guard let data = data else { return nil }
        return SHA256.hash(data: data).hexStr
    }
    
    func documentPath(_ fileName:String) -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent(fileName)
    }
    
    /**
     Return the path for a file with name "fileName" where the original image is identified by hash. The file will be
     created in the documents folder, in a subfolder named after the hash value.
     */
    public func documentPath(hash:String, fileName:String, create:Bool) -> URL? {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let path = paths[0].appendingPathComponent(hash, isDirectory: true)
        if create, !FileManager.default.fileExists(atPath: path.path) {
            do {
                try FileManager.default.createDirectory(at: path, withIntermediateDirectories: false, attributes: .none)
            } catch {
                print(error.localizedDescription)
            }
        }
        if FileManager.default.fileExists(atPath: path.path) {
            return path.appendingPathComponent(fileName)
        }
        return nil
    }
    
    /**
     Return the path for a folder containing all proof files for the image with the given hash value, or nil if no such folder is found.
     */
    public func imageFolder(hash:String) -> URL? {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let path = paths[0].appendingPathComponent(hash, isDirectory: true)
        if FileManager.default.fileExists(atPath: path.path) {
            return path
        }
        return nil
    }
}
