//
//  Activities.swift
//  Proofmode
//
//  Created by N-Pex on 2023-02-27.
//

import SwiftUI
import Foundation

public struct Activity: Identifiable, Codable, Equatable {
    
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

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: CodingKeys.id)
        try container.encode(type, forKey: CodingKeys.type)
        try container.encode(startTime, forKey: CodingKeys.startTime)
    }
    
    public init(id: String, type: ActivityType, startTime: Date) {
        self.id = id
        self.type = type
        self.startTime = startTime
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: CodingKeys.id)
        self.type = try container.decode(ActivityType.self, forKey: CodingKeys.type)
        self.startTime = try container.decode(Date.self, forKey: CodingKeys.startTime)
        self.endTime = nil
    }
}

public enum ActivityType: Codable {
    case mediaCaptured(mediaAssetIdentifiers: [String])
    case mediaShared(hash: String)
    
    enum CodingKeys: String, CodingKey {
        case capture, share
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let identifiers = try? container.decode([String].self, forKey: CodingKeys.capture) {
            self = .mediaCaptured(mediaAssetIdentifiers: identifiers)
            return
        }
        if let hash = try? container.decode(String.self, forKey: CodingKeys.share) {
            self = .mediaShared(hash: hash)
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    public func encode(to encoder: Encoder) throws {
        switch (self) {
        case .mediaCaptured(mediaAssetIdentifiers: let identifiers):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(identifiers, forKey: CodingKeys.capture)
        case .mediaShared(hash: let hash):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(hash, forKey: CodingKeys.share)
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
            Activities.shared.activities.append(Activity(id: "1", type: .mediaCaptured(mediaAssetIdentifiers: []), startTime: Date.now))
            Activities.shared.activities.append(Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now))
        }
        self.load()
        print("Loaded \(self.activities.count) activities")
    }
    
    func getDocumentsDirectory() -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0]
    }
    
    func load() {
        guard !loaded else { return }
        do {
            let url = getDocumentsDirectory().appendingPathComponent("activities.log")
            let data = try String(contentsOf: url, encoding: .utf8)
            let jsonObjects = data.components(separatedBy: .newlines)
            let decoder = JSONDecoder()
            try jsonObjects.forEach { s in
                if let data = s.data(using: .utf8) {
                    let activity = try decoder.decode(Activity.self, from: data)
                    self.activities.append(activity)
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
                let url = getDocumentsDirectory().appendingPathComponent("activities.log")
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
            case .mediaCaptured(let assets):
                if let previous = updatedActivities.last {
                    switch previous.type {
                    case .mediaCaptured(let prevAssets):
                        if isSameDay(date1: activity.startTime, date2: previous.startTime) {
                            // Join them!
                            updatedActivity = Activity(id: activity.id, type: .mediaCaptured(mediaAssetIdentifiers: prevAssets + assets), startTime: activity.startTime)
                            let _ = updatedActivities.popLast()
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
