//
//  Photo.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import SwiftUI
import Photos

class Photo: NSObject {
    public var isGeneratingProof: Bool = false
    
    init(asset: PHAsset) {
        self.asset = asset
        super.init()
    }
    
    func load(force:Bool, done:@escaping (Bool)->Void) {
        self.isGeneratingProof = true
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .none
        if let originalPhoto = PHAssetResource.assetResources(for: self.asset).first(where: { (resource) -> Bool in
            resource.type == .photo || resource.type == .video
        }) {
            self.assetType = originalPhoto.type
            
            // Get modification date and original file name
            //
            if let modifyDate = self.asset.modificationDate {
                self.modifiedDate = modifyDate
                self.modified = Util.fullDateFormatter.string(from: modifyDate)
            }
            self.fileName = originalPhoto.originalFilename
            if self.fileName == nil {
                if let creationDate = self.asset.creationDate {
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
                    self.photoHash = Proof.shared.getProof(for: self, with: data, force: force)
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
    }
        
    var asset: PHAsset
    var assetType: PHAssetResourceType = .photo
    var data: Data?
    var photoHash: String?
    var fileName: String?
    var modified: String?
    var modifiedDate: Date?
    
    var filenameOrDefault:String {
        return (fileName ?? (assetType == .video ? "video" : "image")).lowercased()
    }
    
    var hasProof: Bool {
        // For now, if hash has been set, we have proof! TODO - maybe change this, so that
        // hash if just the hash value of the original file.
        return photoHash != nil
    }
}

class PhotoCollection: ObservableObject {
    init(photos:[Photo]) {
        self.photos = photos
    }
    
    // MARK: -
    @Published var photos: [Photo]
}
