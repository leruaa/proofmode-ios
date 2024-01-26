//
//  CameraSession.swift
//  Proofmode
//
//  Created by N-Pex on 2024-01-24.
//

import SwiftUI
import CameraManager
import Photos
import LegacyUTType

class CameraSession: ObservableObject {
    @Published var itemsBeingProcessed: Bool = false
    
    private var processingItems: [Int64: CameraItem] = [:]
    private var cancellables = [AnyObject]()
    private var whenSavedCallback: (([CameraItem]) -> Void)? = nil
    
    init() {
    }
    
    public var count: Int {
        get {
            return processingItems.count
        }
    }
    
    public var cameraItemsOrdered: [CameraItem] {
        get {
            return self.processingItems.values.sorted(by: { left, right in
                return (left.creationDate?.timeIntervalSince1970 ?? 0) < (right.creationDate?.timeIntervalSince1970 ?? 0)
            })
        }
    }
    
    public func addItem(_ id: Int64, type: UTType) {
        let ci = CameraItem(nil, mediaData: Data(), mediaType: type, save: false)
        ci.modifiedDate = Date(milliseconds: id)
        ci.state = .saving
        ci.fileName =  "\(id).\(type == UTType.video ? "mp4" : "jpg")"
        self.processingItems.updateValue(ci, forKey: id)
        self.updateItemsBeingProcessed()
        
        let c = ci.objectWillChange.sink(receiveValue: {
            self.updateItemsBeingProcessed()
        })
        
        // Important: You have to keep the returned value allocated,
        // otherwise the sink subscription gets cancelled
        self.cancellables.append(c)
        self.update()
    }
    
    public func setItemData(id: Int64, captureResult: CaptureResult) {
        guard let cameraItem = self.processingItems[id] else { return }
        if case .success(let content) = captureResult, let data = content.asData {
            cameraItem.data = data
            DispatchQueue.main.async {
                print("Data is changing!")
                cameraItem.objectWillChange.send()
            }
            
            // Sign and save
                DispatchQueue.global(qos: .utility).async {
                    let (signedUrl, signedData) = Settings.shared.optionCredentials ? C2PAHelper.shared.signData(data: data, filename: cameraItem.filenameOrDefault, isCapture: true) : (nil, data)
                    cameraItem.mediaUrl = signedUrl
                    cameraItem.data = signedData
                    cameraItem.save { _ in
                        DispatchQueue.main.async {
                            if let signedUrl = signedUrl {
                                try? FileManager.default.removeItem(at: signedUrl)
                            }
                            self.processingItems.removeValue(forKey: id)
                            self.updateItemsBeingProcessed()
                            cameraItem.objectWillChange.send()
                        }
                    }
                }
            }
            else {
                DispatchQueue.main.async {
                    self.processingItems.removeValue(forKey: id)
                    self.updateItemsBeingProcessed()
                }
            }
    }
    
    public func update() {
        DispatchQueue.main.async {
            self.objectWillChange.send()
        }
    }
    
    private func updateItemsBeingProcessed() {
        self.itemsBeingProcessed = processingItems.values.contains(where: { ci in
            switch ci.state {
            case .initial:
                return true
            case .saving:
                return true
            default: return false
            }
        })
        if !self.itemsBeingProcessed, let callback = self.whenSavedCallback {
            self.whenSavedCallback = nil
            DispatchQueue.main.async {
                callback(self.cameraItemsOrdered)
            }
        }
    }
    
    private func add(id: Int64, _ cameraItem: CameraItem) {
//        cameraItem.modifiedDate = Date(milliseconds: id)
//        self.cameraItems.insert(cameraItem)
//        let c = cameraItem.objectWillChange.sink(receiveValue: {
//            self.updateItemsBeingProcessed()
//        })
//        
//        // Important: You have to keep the returned value allocated,
//        // otherwise the sink subscription gets cancelled
//        self.cancellables.append(c)
//        self.update()
    }
    
    public func addPhotoItemRemove(id: Int64, captureResult: CaptureResult) {
//        if case .success(let content) = captureResult, let data = content.asData {
//            let filename = "\(id).jpg"
//            let ci = CameraItem(nil, mediaData: data, mediaType: UTType.image, save: false)
//            self.add(id: id, ci)
//            
//            // Sign and save
//            DispatchQueue.global(qos: .utility).async {
//                let (signedUrl, signedData) = Settings.shared.optionCredentials ? C2PAHelper.shared.signData(data: data, filename: filename, isCapture: true) : (nil, data)
//                ci.mediaUrl = signedUrl
//                ci.data = signedData
//                ci.save { _ in
//                    DispatchQueue.main.async {
//                        if let signedUrl = signedUrl {
//                            try? FileManager.default.removeItem(at: signedUrl)
//                        }
//                        self.processingItems.remove(id)
//                        self.updateItemsBeingProcessed()
//                    }
//                }
//            }
//        }
//        else {
//            DispatchQueue.main.async {
//                self.processingItems.remove(id)
//                self.updateItemsBeingProcessed()
//            }
//        }
////        if case .success(let content) = captureResult, let data = content.asData {
////            //DispatchQueue.global(qos: .userInitiated).async {
////                //                                        if let imageSource = CGImageSourceCreateWithData(data as CFData, nil) {
////                //                                            let imageProperties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil)
////                //                                            if let dict = imageProperties as? [String: Any] {
////                //                                                print(dict)
////                //                                            }
////                //                                        }
////
////                let filename = "\(id).jpg"
////                let (signedUrl, signedData) = Settings.shared.optionCredentials ? C2PAHelper.shared.signData(data: data, filename: filename, isCapture: true) : (nil, data)
////                let ci = (signedUrl != nil) ? CameraItem(nil, mediaUrl: signedUrl!, mediaType: UTType.image, save: true) { ci in
////                    DispatchQueue.main.async {
////                        try? FileManager.default.removeItem(at: signedUrl!)
////                        self.processingItems.remove(id)
////                        self.updateItemsBeingProcessed()
////                    }
////                } : CameraItem(nil, mediaData: signedData!, mediaType: UTType.image, save: true) { ci in
////                    DispatchQueue.main.async {
////                        self.processingItems.remove(id)
////                        self.updateItemsBeingProcessed()
////                    }
////                }
////                DispatchQueue.main.async {
////                    self.add(id: id, ci)
////                }
////            //}
////        }
////        else {
////            DispatchQueue.main.async {
////                self.processingItems.remove(id)
////                self.updateItemsBeingProcessed()
////            }
////        }
    }
    
    public func addVideoItem(id: Int64, url: URL) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            let filename = "\(id).mp4"
//            let signedUrl = Settings.shared.optionCredentials ? C2PAHelper.shared.signUrl(url: url, filename: filename, isCapture: true) : url
//            let ci = CameraItem(nil, mediaUrl: signedUrl, mediaType: UTType.video, save: true){ ci in
//                DispatchQueue.main.async {
//                    try? FileManager.default.removeItem(at: url)
//                    try? FileManager.default.removeItem(at: signedUrl)
//                    self.processingItems.remove(id)
//                    self.updateItemsBeingProcessed()
//                }
//            }
//            DispatchQueue.main.async {
//                self.add(id: id, ci)
//            }
//        }
    }
    
    /***
     Wait until all items have been signed and saved, then call the given block! */
    public func whenSaved(then: @escaping ([CameraItem]) -> Void) {
        self.whenSavedCallback = then
        self.updateItemsBeingProcessed()
    }
}

fileprivate extension Date {
    init(milliseconds:Int64) {
        self = Date(timeIntervalSince1970: TimeInterval(milliseconds) / 1000)
    }
}
