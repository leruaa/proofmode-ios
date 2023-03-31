//
//  Activities.swift
//  Proofmode
//
//  Created by N-Pex on 2023-02-27.
//

import SwiftUI
import Foundation

struct Activity: Identifiable, Codable, Equatable {
    
    public var id: String
    
    var type: ActivityType
    var startTime: Date
    var endTime: Date?
    
    enum CodingKeys: String, CodingKey {
        case id, type, startTime, endTime
    }

    public static func == (lhs: Activity, rhs: Activity) -> Bool {
        return lhs.id == rhs.id
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: CodingKeys.id)
        try container.encode(type, forKey: CodingKeys.type)
        try container.encode(startTime, forKey: CodingKeys.startTime)
    }
    
    init(type: ActivityType, startTime: Date) {
        self.id = UUID().uuidString
        self.type = type
        self.startTime = startTime
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: CodingKeys.id)
        self.type = try container.decode(ActivityType.self, forKey: CodingKeys.type)
        self.startTime = try container.decode(Date.self, forKey: CodingKeys.startTime)
        self.endTime = nil
    }
}

struct SharedItemInfo: Codable {
    
    public var localAssetIdentifier: String?
    public var hash: String?
    
    enum CodingKeys: String, CodingKey {
        case assetIdentifier, hash
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(localAssetIdentifier, forKey: CodingKeys.assetIdentifier)
        try container.encodeIfPresent(hash, forKey: CodingKeys.hash)
    }
    
    init(localAssetIdentifier: String?, hash: String?) {
        self.localAssetIdentifier = localAssetIdentifier
        self.hash = hash
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.localAssetIdentifier = try container.decodeIfPresent(String.self, forKey: CodingKeys.assetIdentifier)
        self.hash = try container.decodeIfPresent(String.self, forKey: CodingKeys.hash)
    }
}

enum ActivityType: Codable {
    case mediaCaptured(items: [CameraItem])
    case mediaShared(items: [CameraItem], fileName: String)
    
    enum CodingKeys: String, CodingKey {
        case capture, share
    }

    enum ShareCodingKeys: String, CodingKey {
        case shareItems, shareFilename
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let identifiers = try? container.decode([String].self, forKey: CodingKeys.capture) {
            self = .mediaCaptured(items: identifiers.map({CameraItem(assetIdentifier: $0) }))
            return
        }
        if let shareContainer = try? container.nestedContainer(keyedBy: ShareCodingKeys.self, forKey: CodingKeys.share) {
            let identifierTuples = try shareContainer.decode([SharedItemInfo].self, forKey: ShareCodingKeys.shareItems)
            let fileName = try shareContainer.decode(String.self, forKey: ShareCodingKeys.shareFilename)
            self = .mediaShared(items: identifierTuples.map({
                let item = CameraItem(assetIdentifier: $0.localAssetIdentifier ?? "")
                item.mediaItemHash = $0.hash
                return item
            }), fileName: fileName)
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    public func encode(to encoder: Encoder) throws {
        switch (self) {
        case .mediaCaptured(items: let items):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(items.map({$0.localAssetIdentifier}), forKey: CodingKeys.capture)
        case .mediaShared(items: let items, fileName: let fileName):
            var container = encoder.container(keyedBy: CodingKeys.self)
            var shareContainer = container.nestedContainer(keyedBy: ShareCodingKeys.self, forKey: CodingKeys.share)
            try shareContainer.encode(items.map({SharedItemInfo(localAssetIdentifier: $0.localAssetIdentifier, hash: $0.mediaItemHash)}), forKey: ShareCodingKeys.shareItems)
            try shareContainer.encode(fileName, forKey: ShareCodingKeys.shareFilename)
        }
    }
}

public enum ActivityError: Error {
    case failedToDecodeActivity
    case failedToWriteActivityLog(error: String)
}

class Activities: ObservableObject {
    static let shared = Activities()
    
    @Published var loaded = false
    @Published var activities: [Activity] = []
   
    init() {
        if EnvironmentValues.gIsPreview {
            activities.append(Activity(type: .mediaCaptured(items: Array(0...20).map({CameraItem(assetIdentifier: "\($0)")})
), startTime: Date.now))
            //activities.append(Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now))
        } else {
            self.load()
        }
        print("Loaded \(self.activities.count) activities")
    }
    
    func getDocumentsDirectory() -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0]
    }
    
    func load() {
        
        let fileManager = FileManager.default
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: documentsURL, includingPropertiesForKeys: nil)
            print("Files \(fileURLs)")
            // process files
        } catch {
            print("Error while enumerating files \(documentsURL.path): \(error.localizedDescription)")
        }
        
        
        guard !loaded else { return }
        do {
            let url = getDocumentsDirectory().appendingPathComponent("activities2.log")
            let data = try String(contentsOf: url, encoding: .utf8)
            let jsonObjects = data.components(separatedBy: .newlines)
            let decoder = JSONDecoder()
            jsonObjects.forEach { s in
                if let data = s.data(using: .utf8) {
                    if let activity = try? decoder.decode(Activity.self, from: data) {
                        self.activities.append(activity)
                    }
                }
            }
            self.loaded = true
        } catch {}
        self.consolidate()
        self.objectWillChange.send()
    }
    
    func saveActivity(activity: Activity) {
        do {
            let encoder = JSONEncoder()
            let encoded = try encoder.encode(activity)
            if let encodedString = String(data: encoded, encoding: .utf8) {
                let url = getDocumentsDirectory().appendingPathComponent("activities2.log")
                try (encodedString + "\n").appendToFile(url: url)
            }
        } catch {
            print("Failed to log activity")
        }
    }
    
    func addActivity(activity: Activity) {
        self.saveActivity(activity: activity)
        self.activities.append(activity)
    }
    
    
    /**
     Consolidate activities by grouping together consecutive "capture" activities that are taken on the same day.
     */
    func consolidate() {
        var updatedActivities: [Activity] = []
        
        func isSameDay(date1: Date, date2: Date) -> Bool {
            let diff = Calendar.current.dateComponents([.day], from: date1, to: date2)
            if diff.day == 0 {
                return true
            } else {
                return false
            }
        }
        
        self.activities.forEach { activity in
            var updatedActivity = activity
            switch activity.type {
            case .mediaCaptured(let items):
                if let previous = updatedActivities.last {
                    switch previous.type {
                    case .mediaCaptured(let prevItems):
                        if isSameDay(date1: activity.startTime, date2: previous.startTime) {
                            // Join them, but only if not from today (for today we keep items separated so you can easily find "photos you just captured".
                            if !activity.startTime.isFromLatestDay() {
                                updatedActivity = Activity(type: .mediaCaptured(items: prevItems + items), startTime: activity.startTime)
                                let _ = updatedActivities.popLast()
                            }
                        }
                        break
                    default: break
                    }
                }
                break
            default: break
            }
            updatedActivities.append(updatedActivity)
        }
        self.activities = updatedActivities
    }
    
    func getAllCapturedItems() -> [CameraItem] {
        // TODO - cache
        self.activities.reduce([], { partialResult, a in
            switch a.type {
            case .mediaCaptured(let items):
                return partialResult + items
            default: return partialResult
            }
        })
        // Remove deleted
        .filter({ item in
            if case .deleted(_) = item.state { return false }
            else { return true }
        })
    }
}

extension String {
    func appendToFile(url: URL) throws {
        if let data = self.data(using: String.Encoding.utf8) {
            if let fileHandle = FileHandle(forWritingAtPath: url.path) {
                defer {
                    fileHandle.closeFile()
                }
                fileHandle.seekToEndOfFile()
                fileHandle.write(data)
            }
            else {
                try data.write(to: url, options: .atomic)
            }
        }
    }
}


// FROM https://gist.github.com/norsez/aa3f11c0e875526e5270e7791f3891fb

/**
 Extension to save/load a JSON object by filename. (".json" extension is assumed and automatically added.)
 */
extension JSONSerialization {
    
    static func loadJSON(withFilename filename: String) throws -> Any? {
        let fm = FileManager.default
        let urls = fm.urls(for: .documentDirectory, in: .userDomainMask)
        if let url = urls.first {
            var fileURL = url.appendingPathComponent(filename)
            fileURL = fileURL.appendingPathExtension("json")
            let data = try Data(contentsOf: fileURL)
            let jsonObject = try JSONSerialization.jsonObject(with: data, options: [.mutableContainers, .mutableLeaves])
            return jsonObject
        }
        return nil
    }
    
    static func save(jsonObject: Any, toFilename filename: String) throws -> Bool{
        let fm = FileManager.default
        let urls = fm.urls(for: .documentDirectory, in: .userDomainMask)
        if let url = urls.first {
            var fileURL = url.appendingPathComponent(filename)
            fileURL = fileURL.appendingPathExtension("json")
            let data = try JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted])
            try data.write(to: fileURL, options: [.atomicWrite])
            return true
        }
        
        return false
    }
}
