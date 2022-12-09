//
//  AssetProcessingOperation.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import Foundation
import Photos

class MediaItemProcessingOperation: Operation {

    enum State: String {
        case isReady
        case isExecuting
        case isFinished
    }
    
    let mediaItem:MediaItem
    
    init(mediaItem:MediaItem) {
        self.mediaItem = mediaItem
        super.init()
    }
        
    var state: State = .isReady {
        willSet(newValue) {
            willChangeValue(forKey: state.rawValue)
            willChangeValue(forKey: newValue.rawValue)
        }
        didSet {
            didChangeValue(forKey: oldValue.rawValue)
            didChangeValue(forKey: state.rawValue)
            print("Op state: \(state)")
        }
    }
 
    override var isAsynchronous: Bool { true }
    override var isExecuting: Bool { state == .isExecuting }
    override var isFinished: Bool {
        if isCancelled && state != .isExecuting { return true }
        return state == .isFinished
    }

    override func start() {
        guard !isCancelled else { return }

        state = .isExecuting
        mediaItem.load(force: true) { success in
            self.state = .isFinished
        }
    }
}
