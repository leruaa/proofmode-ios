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
    
    init(asset: PHAsset) {
        self.asset = asset
        super.init()
    }
    
    init(mediaUrl: URL, mediaType: PHAssetResourceType) {
        self.mediaUrl = mediaUrl
        self.assetType = mediaType
        super.init()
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
                if let modifyDate = asset.modificationDate {
                    self.modifiedDate = modifyDate
                    self.modified = Util.fullDateFormatter.string(from: modifyDate)
                }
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
                if let modifyDate = attr[FileAttributeKey.modificationDate] as? Date {
                    self.modifiedDate = modifyDate
                    self.modified = Util.fullDateFormatter.string(from: modifyDate)
                }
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
        } else {
            // Invalid type
            isGeneratingProof = false
            done(false)
        }
    }
        
    private var asset: PHAsset?
    private var mediaUrl: URL?
    
    var assetType: PHAssetResourceType = .photo
    var data: Data?
    var mediaItemHash: String?
    var fileName: String?
    var modified: String?
    var modifiedDate: Date?
    
    var filenameOrDefault:String {
        return (fileName ?? (assetType == .video ? "video" : "image")).lowercased()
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
