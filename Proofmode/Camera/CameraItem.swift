//
//  CameraItem.swift
//  Proofmode
//
//  Created by N-Pex on 2023-01-24.
//

import SwiftUI
import Photos
import LibProofMode
import LegacyUTType

enum CameraItemState {
    case initial
    case saving
    case savedToLibrary(String)
    case failed(String)
    case deleted(String)
}

class CameraItem: MediaItem, ObservableObject, Identifiable {
    var state: CameraItemState = .initial {
        didSet {
            switch self.state {
            case .savedToLibrary(_):
                // Saved, now generate proof!
                Proof.shared.process(mediaItem: self, options: Settings.shared.toProofGenerationOptions()) { _ in
                    // Send change event, so UI can stop showing spinner etc.
                    self.objectWillChange.send()
                }
            default: break
            }
        }
    }

    override var isGeneratingProof: Bool {
        didSet {
            DispatchQueue.main.async {
                self.objectWillChange.send()
            }
        }
    }
    
    var localAssetIdentifier: String? = nil
    
    init(assetIdentifier: String) {
        localAssetIdentifier = assetIdentifier
        let results = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil)
        if let first = results.firstObject {
            super.init(asset: first)
        } else {
            state = .deleted(assetIdentifier)
            super.init(mediaData: Data())
        }
    }
    
    override init(asset: PHAsset) {
        self.localAssetIdentifier = asset.localIdentifier
        super.init(asset: asset)
    }
    
    init(mediaUrl: URL, mediaType: (any UTTypeProtocol)? = nil, save: Bool = true, fileName: String? = nil) {
        super.init(mediaUrl: mediaUrl, mediaType: mediaType)
        if save {
            self.save()
        }
    }
    
    init(mediaData: Data, mediaType: (any UTTypeProtocol)? = nil, save: Bool = true, modifiedDate: Date? = nil, fileName: String? = nil) {
        super.init(mediaData: mediaData, mediaType: mediaType, modifiedDate: modifiedDate)
        if save {
            self.save()
        }
    }
    
    private func setState(_ state: CameraItemState) {
        if Thread.current.isMainThread {
            self.state = state
        } else {
            DispatchQueue.main.async {
                self.state = state
            }
        }
    }
    
    public var creationDate: Date? {
        if let asset = self.asset {
            return asset.creationDate
        }
        return self.modifiedDate
    }
    
    /**
        If we have write access to the photo library, save there.
     */
    func save() {
        self.setState(.saving)
        if PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized {
            self.saveToLibrary()
        } else if PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined {
            // Ask the user
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                if status == .authorized {
                    self.saveToLibrary()
                } else {
                    self.setState(.failed("No photo library access"))
                }
            }
        } else {
            self.setState(.failed("No photo library access"))
        }
    }
    
    private func saveToLibrary() {
        if let data = self.data, let image = UIImage(data: data) {
            storeImage(image: image) { assetIdentifier in
                if let assetIdentifier = assetIdentifier, let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil).firstObject {
                    self.asset = asset
                    self.setState(.savedToLibrary(assetIdentifier))
                } else {
                    self.setState(.failed("Failed to save"))
                }
            }
        } else if let url = self.mediaUrl {
            storeVideo(video: url) { assetIdentifier in
                if let assetIdentifier = assetIdentifier, let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil).firstObject {
                    self.asset = asset
                    self.setState(.savedToLibrary(assetIdentifier))
                } else {
                    self.setState(.failed("Failed to save"))
               }
            }
        } else {
            self.setState(.failed("No input data"))
        }
    }
    
    private func storeImage(image:UIImage,completion:@escaping (String?) -> Void){
        var createdObject: PHObjectPlaceholder?
        
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAsset(from: image)
            createdObject = request.placeholderForCreatedAsset
            self.localAssetIdentifier = createdObject?.localIdentifier
        }) { saved, error in
            completion(saved ? createdObject?.localIdentifier : nil)
        }
    }
    
    private func storeVideo(video:URL,completion:@escaping (String?) -> Void){
        var createdObject: PHObjectPlaceholder?
        
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: video)
            createdObject = request?.placeholderForCreatedAsset
            self.localAssetIdentifier = createdObject?.localIdentifier
        }) { saved, error in
            completion(saved ? createdObject?.localIdentifier : nil)
        }
    }
}

class CameraItems: ObservableObject {
    @Published var cameraItems: [CameraItem]
    private var cancellables = [AnyObject]()
    
    init(cameraItems:[CameraItem]) {
        self.cameraItems = cameraItems
    }
}

class ObservedCameraItems: ObservableObject {
    var cameraItems: [CameraItem]
    private var cancellables = [AnyObject]()
    
    init() {
        cameraItems = []
    }
    
    func setItems(cameraItems:[CameraItem]) {
        self.cameraItems = cameraItems
        self.cameraItems.forEach({
            let c = $0.objectWillChange.sink(receiveValue: {
                self.objectWillChange.send()
            })
            
            // Important: You have to keep the returned value allocated,
            // otherwise the sink subscription gets cancelled
            self.cancellables.append(c)
        })
        self.objectWillChange.send()
    }
}
