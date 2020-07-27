//
//  Photo.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import SwiftUI
import Photos

class Photo: NSObject {
    init(asset: PHAsset) {
        self.asset = asset
        super.init()
    }
    
    func load(force:Bool, done:@escaping ()->Void) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .none
        PHImageManager.default().requestImage(for: self.asset, targetSize: PHImageManagerMaximumSize, contentMode: .default, options: options) { (image, details) in
            if let data = image?.pngData() {
                self.photoHash = Proof.shared.getProof(for: self, with: data, force: force)
                let resources = PHAssetResource.assetResources(for: self.asset)
                if let modifyDate = self.asset.modificationDate {
                    self.modified = PhotoProcessingOperation.dateFormatter.string(from: modifyDate)
                }
                self.fileName = resources.first?.originalFilename
                if self.fileName == nil {
                    if let creationDate = self.asset.creationDate {
                        self.fileName = PhotoProcessingOperation.dateFormatter.string(from: creationDate)
                    }
                }
            }
            done()
        }
    }
        
    var asset: PHAsset
    var data: Data?
    var photoHash: String?
    var fileName: String?
    var modified: String?
    
    var filenameOrDefault:String {
        return fileName ?? "img"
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
