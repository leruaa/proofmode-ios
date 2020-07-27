//
//  MediaWatcher.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-22.
//

import Foundation
import Photos

class MediaWatcher: NSObject, PHPhotoLibraryChangeObserver {
    static let shared = MediaWatcher()

    var lastPhotoLibraryFetchResult:PHFetchResult<PHAsset>? = nil
    
    fileprivate override init() {
        super.init()
        PHPhotoLibrary.requestAuthorization { (status) in
            if status == .authorized {
                let fetchOptions = PHFetchOptions()
                fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
                self.lastPhotoLibraryFetchResult = PHAsset.fetchAssets(with: .image, options: fetchOptions)
                PHPhotoLibrary.shared().register(self)
            }
        }
    }
    
    func update() {
        //TODO
    }
    
    func photoLibraryDidChange(_ changeInstance: PHChange) {
        guard
            let last = lastPhotoLibraryFetchResult,
            let fetchResultChangeDetails = changeInstance.changeDetails(for: last) else {
                print("No change in fetchResultChangeDetails")
                return;
        }
        print("Contains changes")
        lastPhotoLibraryFetchResult = fetchResultChangeDetails.fetchResultAfterChanges
 
        //        // Is doProof on?
        //        if Settings.shared.isOn {
        let completedOperation = BlockOperation {
            DispatchQueue.main.async {
                print("done")
            }
        }
        for asset in fetchResultChangeDetails.insertedObjects {
            let op = PhotoProcessingOperation(photo: Photo(asset: asset))
            completedOperation.addDependency(op)
            Proof.shared.processingQueue.addOperation(op)
        }
        Proof.shared.processingQueue.addOperation(completedOperation)
     }
}
