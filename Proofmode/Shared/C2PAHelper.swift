//
//  C2PAHelper.swift
//  Proofmode
//
//  Created by N-Pex on 2023-11-17.
//

import C2PA
import Foundation
import CryptoKit
import LibProofMode
import OSLog

open class C2PAHelper: NSObject {
    public static let shared = C2PAHelper()
    
    public func signData(data: Data, filename: String, isCapture: Bool) async -> (URL?, Data?) {
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let imagePath = tempDirectoryURL.appendingPathComponent(filename)
        let outputPath = imagePath.deletingPathExtension().deletingLastPathComponent().appendingPathComponent(imagePath.deletingPathExtension().lastPathComponent + "_c2pa", isDirectory: false).appendingPathExtension(imagePath.pathExtension)
        do {
            try? FileManager.default.removeItem(at: outputPath)
            try data.write(to: imagePath, options: [.atomic])
            if await signFile(inputPath: imagePath, inputData: data, outputPath: outputPath, isCapture: isCapture) {
                let output = try? Data(contentsOf: outputPath, options: [.uncached])
                return (outputPath, output ?? data)
            }
        } catch {}
        return (nil, data)
    }
    
    public func signUrl(url: URL, filename: String, isCapture: Bool) async -> URL {
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let inputPath = tempDirectoryURL.appendingPathComponent(filename)
        let outputPath = inputPath.deletingPathExtension().deletingLastPathComponent().appendingPathComponent(inputPath.deletingPathExtension().lastPathComponent + "_c2pa", isDirectory: false).appendingPathExtension(inputPath.pathExtension)
        do {
            try? FileManager.default.removeItem(at: outputPath)
            try FileManager.default.copyItem(at: url, to: inputPath)
            if await signFile(inputPath: inputPath, inputData: nil, outputPath: outputPath, isCapture: isCapture) {
                return outputPath
            }
        } catch {}
        return url
    }
    
    private func signFile(inputPath: URL, inputData: Data?, outputPath: URL, isCapture: Bool) async -> Bool {
        do {
//            let signer = try await C2PAManager.shared.createRemoteSigner()
            let signer = try await C2PAManager.shared.createKeychainSigner(keyTag: "proofmode")
            
            let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "ProofMode"
            let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""

            var assertions: [[String: Any]] = []

            // Add location assertion if available
            if Settings.shared.optionLocation {
                let location = LocationManager.shared.getLocation()
                if
                    let latS = location[.locationLatitude],
                    let lonS = location[.locationLongitude],
                    let lat = Double(latS),
                    let lon = Double(lonS),
                    let locationTime = location[.locationTime],
                    let locationTimeInt = Int(locationTime) {
                    let coords = coordinateToDMS(latitude: lat, longitude: lon)
                    let locationDate = Date(timeIntervalSince1970: TimeInterval(locationTimeInt / 1_000))
                    let locationAssertion: [String: Any] = [
                        "label": "stds.exif",
                        "data": [
                            "exif:GPSLatitude": coords.latitude,
                            "exif:GPSLongitude": coords.longitude,
                            "exif:GPSTimeStamp": ISO8601DateFormatter().string(from: locationDate)
                        ]
                    ]
                    assertions.append(locationAssertion)
                }
            }
            
            // Add creation time assertion with signing method details
            let creationAssertion: [String: Any] = [
                "label": "c2pa.actions",
                "data": [
                    "actions": [
                        isCapture ? [
                            "action": "c2pa.created",
                            "when": ISO8601DateFormatter().string(from: Date()),
                            "softwareAgent": appName + " " + appVersion,
                            "description": "Captured by \(appName)",
                            "digitalSourceType": Constants.DigitalSourceType.camera
                        ] : [
                            "action": "c2pa.placed",
                            "when": ISO8601DateFormatter().string(from: Date()),
                            "softwareAgent": appName + " " + appVersion,
                            "description": "Imported to \(appName)"
                        ]
                    ]
                ]
            ]
            assertions.append(creationAssertion)
            
            
            let manifest: [String: Any] = [
                "claim_generator": appName + " " + appVersion,
                "title": inputPath.lastPathComponent,
                "assertions": assertions
            ]
            
            let jsonData = try JSONSerialization.data(withJSONObject: manifest)
            guard let manifestJSON = String(data: jsonData, encoding: .utf8) else {
                throw C2PAManagerError.manifestCreationFailed
            }
            
            let builder = try Builder(manifestJSON: manifestJSON)
            let sourceStream = inputData != nil ? try Stream(data: inputData!) : try Stream(fileURL: inputPath, truncate: false)
            let destStream = try Stream(fileURL: outputPath, truncate: true)
            
            os_log("Starting builder.sign operation", log: Logger.signing, type: .info)
            os_log("  Format: image/jpeg", log: Logger.signing, type: .debug)
            os_log("  Input: %{public}@", log: Logger.signing, type: .debug, inputPath.lastPathComponent)
            os_log("  Output: %{public}@", log: Logger.signing, type: .debug,outputPath.lastPathComponent)
            
            do {
                try builder.sign(
                    format: "image/jpeg",
                    source: sourceStream,
                    destination: destStream,
                    signer: signer
                )
                os_log("builder.sign completed successfully", log: Logger.signing, type: .info)
            } catch {
                os_log(
                    "builder.sign failed with error: %{public}@", log: Logger.signing, type: .error,
                    String(describing: error))
                
                // Check if it's a C2PA error
                if let c2paError = error as? C2PAError {
                    os_log("C2PA Error type: %{public}@", log: Logger.signing, type: .error, String(describing: c2paError))
                }
                
                throw error
            }
            return true
        } catch {}
        return false
    }
    
    private func sha256(data: Data?) -> String? {
        guard let data = data else { return nil }
        return SHA256.hash(data: data).hexStr
    }
    
    // From: https://stackoverflow.com/questions/35120793/convert-mapkit-latitude-and-longitude-to-dms-format
    private func coordinateToDMS(latitude: Double, longitude: Double) -> (latitude: String, longitude: String) {
        let latDegrees = abs(Int(latitude))
        let latMinutes = abs(Int((latitude * 3600).truncatingRemainder(dividingBy: 3600) / 60))
        let latSeconds = Double(abs((latitude * 3600).truncatingRemainder(dividingBy: 3600).truncatingRemainder(dividingBy: 60)))
        
        let lonDegrees = abs(Int(longitude))
        let lonMinutes = abs(Int((longitude * 3600).truncatingRemainder(dividingBy: 3600) / 60))
        let lonSeconds = Double(abs((longitude * 3600).truncatingRemainder(dividingBy: 3600).truncatingRemainder(dividingBy: 60) ))
        
        return (String(format:"%d° %d' %.3f\" %@", latDegrees, latMinutes, latSeconds, latitude >= 0 ? "N" : "S"),
                String(format:"%d° %d' %.3f\" %@", lonDegrees, lonMinutes, lonSeconds, longitude >= 0 ? "E" : "W"))
    }
}

fileprivate extension Digest {
    var bytes: [UInt8] { Array(makeIterator()) }
    var data: Data { Data(bytes) }
    
    var hexStr: String {
        bytes.map { String(format: "%02X", $0) }.joined()
    }
}
