//
//  CameraItem.swift
//  Proofmode
//
//  Created by N-Pex on 2023-01-24.
//

import SwiftUI
import Photos
import LibProofMode

class CameraItem: ObservableObject, Identifiable {
    @Published var selected: Bool = true
    @Published var thumbnailImage: UIImage?

    let data: Data?
    let url: URL?
    
    // Saving and converting to mediaItem can take some time, so use a semaphore to indicate completeness.
    var mediaItem: MediaItem?
    var mediaItemFailed: Bool
    var mediaItemSemaphore: DispatchSemaphore = DispatchSemaphore(value: 0)
    
    init(data: Data?, url: URL?) {
        self.data = data
        self.url = url
        self.mediaItemFailed = false
        toMediaItem { mediaItem in
            self.mediaItem = mediaItem
            self.mediaItemFailed = (mediaItem == nil)
            self.mediaItemSemaphore.signal()
        }
    }

    func asMediaItem() -> MediaItem? {
        let result = mediaItemSemaphore.wait(timeout: .now().advanced(by: .seconds(30)))
        if result == .timedOut {
            return nil
        }
        return self.mediaItem
    }
    /**
        If we have write access to the photo library, save there and return a media item pointing to the asset.
        Otherwise, just use the data captured from the camera.
     */
    private func toMediaItem(completion:@escaping (MediaItem?) -> Void) {
        if PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized {
            self.toMediaItemViaLibrary(completion: completion)
        } else if PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined {
            // Ask the user
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                if status == .authorized {
                    self.toMediaItemViaLibrary(completion: completion)
                } else {
                    self.toMediaItemViaCapturedData(completion: completion)
                }
            }
        } else {
            self.toMediaItemViaCapturedData(completion: completion)
        }
    }
    
    private func toMediaItemViaCapturedData(completion:@escaping (MediaItem?) -> Void) {
        if let data = self.data {
            completion(MediaItem(mediaData: data, mediaType: UTType.image, modifiedDate: Date.now))
        } else if let url = self.url {
            completion(MediaItem(mediaUrl: url, mediaType: UTType.movie))
        } else {
            completion(nil)
        }
    }
    
    private func toMediaItemViaLibrary(completion:@escaping (MediaItem?) -> Void) {
        if let data = self.data, let image = UIImage(data: data) {
            storeImage(image: image) { assetIdentifier in
                if let assetIdentifier = assetIdentifier, let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil).firstObject {
                    completion(MediaItem(asset: asset))
                } else {
                    self.toMediaItemViaCapturedData(completion: completion) // Default to data
                }
            }
        } else if let url = self.url {
            storeVideo(video: url) { assetIdentifier in
                if let assetIdentifier = assetIdentifier, let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil).firstObject {
                    completion(MediaItem(asset: asset))
                } else {
                    self.toMediaItemViaCapturedData(completion: completion) // Default to data
                }
            }
        } else {
            toMediaItemViaCapturedData(completion: completion) // Default to data
        }
    }
    
    private func storeImage(image:UIImage,completion:@escaping (String?) -> Void){
        var createdObject: PHObjectPlaceholder?
        
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAsset(from: image)
            createdObject = request.placeholderForCreatedAsset
        }) { saved, error in
            completion(saved ? createdObject?.localIdentifier : nil)
        }
    }
    
    private func storeVideo(video:URL,completion:@escaping (String?) -> Void){
        var createdObject: PHObjectPlaceholder?
        
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: video)
            createdObject = request?.placeholderForCreatedAsset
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
