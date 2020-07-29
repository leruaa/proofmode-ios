//
//  AssetProcessingOperation.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import Foundation
import Photos

class PhotoProcessingOperation: Operation {
    
    static var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()
    
    enum State: String {
        case isReady
        case isExecuting
        case isFinished
    }
    
    let photo:Photo
    
    init(photo:Photo) {
        self.photo = photo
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
        photo.load(force: true) { success in
            self.state = .isFinished
        }
    }
}
