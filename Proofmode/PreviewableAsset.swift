//
//  PreviewableAsset.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-21.
//

import SwiftUI
import Photos
import LibProofMode

class PreviewableAsset: CameraItem {
    let loadPreview:( @escaping (UIImage?) -> Void) -> Void

    @Published var thumbnail: UIImage?

    init(asset: PHAsset, loadPreview: @escaping ( @escaping (UIImage?) -> Void) -> Void) {
        self.loadPreview = loadPreview
        super.init(asset: asset)
    }

    init(assetIdentifier: String, loadPreview: @escaping ( @escaping (UIImage?) -> Void) -> Void) {
        self.loadPreview = loadPreview
        super.init(assetIdentifier: assetIdentifier)
    }

    func load() {
        loadPreview({ image in
            self.thumbnail = image
            self.objectWillChange.send()
        })
    }
    
    func unload() {
        // TODO - To be implemented
    }
}
