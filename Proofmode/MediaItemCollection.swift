//
//  Photo.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import SwiftUI
import Photos

class MediaItem: NSObject {
    public var isGeneratingProof: Bool = false
    public var forceGenerateProof: Bool = true
    
    private var asset: PHAsset?
    private var mediaUrl: URL?
    var data: Data?

    init(asset: PHAsset) {
        self.asset = asset
        super.init()
    }
    
    init(mediaUrl: URL, mediaType: PHAssetResourceType) {
        self.mediaUrl = mediaUrl
        self.assetType = mediaType
        super.init()
    }
    
    init(mediaData: Data, mediaType: PHAssetResourceType, modifiedDate: Date?) {
        self.data = mediaData
        self.assetType = mediaType
        self.modifiedDate = modifiedDate
    }
    
    func load(done:@escaping (Bool)->Void) {
        self.isGeneratingProof = true
        if let asset = self.asset {
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.resizeMode = .none
            if let originalPhoto = PHAssetResource.assetResources(for: asset).first(where: { (resource) -> Bool in
                resource.type == .photo || resource.type == .video
            }) {
                self.assetType = originalPhoto.type
                
                // Get modification date and original file name
                //
                self.modifiedDate = asset.modificationDate
                self.fileName = originalPhoto.originalFilename
                if self.fileName == nil {
                    if let creationDate = asset.creationDate {
                        self.fileName = Util.dateFormatter.string(from: creationDate)
                    }
                }
                
                let options = PHAssetResourceRequestOptions()
                options.isNetworkAccessAllowed = false
                
                var data = Data()
                PHAssetResourceManager.default().requestData(for: originalPhoto, options: options, dataReceivedHandler: { (chunk) in
                    data.append(chunk)
                }) { [self] (error) in
                    if error == nil {
                        self.data = data
                        self.mediaItemHash = Proof.shared.getProof(for: self, with: data, force: forceGenerateProof)
                        isGeneratingProof = false
                        done(true)
                    } else {
                        isGeneratingProof = false
                        done(false)
                    }
                }
            } else {
                isGeneratingProof = false
                done(false)
            }
        } else if let mediaUrl = mediaUrl {
            do {
                let attr = try FileManager.default.attributesOfItem(atPath: mediaUrl.path)
                self.modifiedDate = attr[FileAttributeKey.modificationDate] as? Date
                self.fileName = mediaUrl.lastPathComponent
                if self.fileName == nil {
                    if let creationDate = attr[FileAttributeKey.creationDate] as? Date {
                        self.fileName = Util.dateFormatter.string(from: creationDate)
                    }
                }
                let fileCoordinator = NSFileCoordinator()
                var data: Data?
                var error: NSError?
                fileCoordinator.coordinate(readingItemAt: mediaUrl, error: &error) { url in
                    data = try? Data(contentsOf: url)
                }
                if let data = data {
                    self.data = data
                    self.mediaItemHash = Proof.shared.getProof(for: self, with: data, force: forceGenerateProof)
                    isGeneratingProof = false
                    done(true)
                    
                } else {
                    isGeneratingProof = false
                    done(false)
                }
            } catch {
                isGeneratingProof = false
                done(false)
            }
        } else if let data = self.data {
            self.mediaItemHash = Proof.shared.getProof(for: self, with: data, force: forceGenerateProof)
            isGeneratingProof = false
            done(true)
        } else {
            // Invalid type
            isGeneratingProof = false
            done(false)
        }
    }
            
    var assetType: PHAssetResourceType = .photo
    var mediaItemHash: String?
    var fileName: String?
    var modified: String?
    var modifiedDate: Date? {
        didSet {
            if let date = modifiedDate {
                self.modified = Util.fullDateFormatter.string(from: date)
            }
        }
    }
    
    var filenameOrDefault:String {
        if let filename = fileName {
            return filename
        }
        let date = modifiedDate ?? Date.now
        let filename = "\((assetType == .video ? "video" : "photo").lowercased())_\(date.millisecondsSince1970).\(assetType == .video ? "mp4" : "png")"
        return filename
    }
    
    var hasProof: Bool {
        // For now, if hash has been set, we have proof! TODO - maybe change this, so that
        // hash if just the hash value of the original file.
        return mediaItemHash != nil
    }
    
    var uniqueIdentifier: String {
        if let asset = asset {
            return asset.localIdentifier
        }
        return mediaUrl?.absoluteString ?? ""
    }
}

class MediaItemCollection: ObservableObject {
    init(mediaItems:[MediaItem]) {
        self.mediaItems = mediaItems
    }
    
    // MARK: -
    @Published var mediaItems: [MediaItem]
}

extension Date {
    var millisecondsSince1970:Int64 {
        Int64((self.timeIntervalSince1970 * 1000.0).rounded())
    }
    
    init(milliseconds:Int64) {
        self = Date(timeIntervalSince1970: TimeInterval(milliseconds) / 1000)
    }
}
