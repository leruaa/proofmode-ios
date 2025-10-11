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

public struct C2PASigningOptions {
    
    public init(isCapture: Bool, mime: String?) {
        self.isCapture = isCapture
        self.mime = mime ?? "image/jpeg"
        self.blockAI = Constants.SettingsDefault.c2paBlockAI
    }
    
    public init(isCapture: Bool, mime: String? = "image/jpeg", blockAI: Bool) {
        self.isCapture = isCapture
        self.mime = mime ?? "image/jpeg"
        self.blockAI = blockAI
    }
    
    var isCapture: Bool
    var mime: String
    var blockAI: Bool
    
    fileprivate static func defaultOptions() -> C2PASigningOptions {
        return C2PASigningOptions(isCapture: true, mime: "image/jpeg", blockAI: Constants.SettingsDefault.c2paBlockAI)
    }
}


open class C2PAHelper: NSObject {
    public static let shared = C2PAHelper()
    
    public func signData(data: Data, filename: String, options: C2PASigningOptions?) async -> (URL?, Data?) {
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let imagePath = tempDirectoryURL.appendingPathComponent(filename)
        let outputPath = imagePath.deletingPathExtension().deletingLastPathComponent().appendingPathComponent(imagePath.deletingPathExtension().lastPathComponent + "_c2pa", isDirectory: false).appendingPathExtension(imagePath.pathExtension)
        do {
            try? FileManager.default.removeItem(at: outputPath)
            try data.write(to: imagePath, options: [.atomic])
            if await signFile(inputPath: imagePath, inputData: data, outputPath: outputPath, options: options) {
                let output = try? Data(contentsOf: outputPath, options: [.uncached])
                return (outputPath, output ?? data)
            }
        } catch {}
        return (nil, data)
    }
    
    public func signUrl(url: URL, filename: String, options: C2PASigningOptions?) async -> URL {
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let inputPath = tempDirectoryURL.appendingPathComponent(filename)
        let outputPath = inputPath.deletingPathExtension().deletingLastPathComponent().appendingPathComponent(inputPath.deletingPathExtension().lastPathComponent + "_c2pa", isDirectory: false).appendingPathExtension(inputPath.pathExtension)
        do {
            try? FileManager.default.removeItem(at: outputPath)
            try FileManager.default.copyItem(at: url, to: inputPath)
            if await signFile(inputPath: inputPath, inputData: nil, outputPath: outputPath, options: options) {
                return outputPath
            }
        } catch {}
        return url
    }
    
    private func signFile(inputPath: URL, inputData: Data?, outputPath: URL, options: C2PASigningOptions?) async -> Bool {
        do {
            let opts = options ?? C2PASigningOptions.defaultOptions()
            
            let signer = Settings.shared.c2paUseRemoteSigning ? try await C2PAManager.shared.createRemoteSigner() : try await C2PAManager.shared.createKeychainSigner()
            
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
                        opts.isCapture ? [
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
            
            // Block AI
            if opts.blockAI {
                let trainingAssertion: [String: Any] = [
                    "label": "cawg.training-mining",
                    "data": [
                        "entries": [
                            "cawg.ai_training": [
                                "use": "notAllowed"
                            ],
                            "cawg.ai_generative_training": [
                                "use": "notAllowed"
                            ],
                            "cawg.data_mining": [
                                "use": "notAllowed"
                            ],
                            "cawg.ai_inference": [
                                "use": "notAllowed"
                            ]
                        ]
                    ]
                ]
                assertions.append(trainingAssertion)
            }
            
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
            os_log("  Format: %{mime}@", log: Logger.signing, type: .debug, opts.mime)
            os_log("  Input: %{public}@", log: Logger.signing, type: .debug, inputPath.lastPathComponent)
            os_log("  Output: %{public}@", log: Logger.signing, type: .debug,outputPath.lastPathComponent)
            
            do {
                try builder.sign(
                    format: opts.mime,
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
