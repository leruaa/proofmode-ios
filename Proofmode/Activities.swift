//
//  Activities.swift
//  Proofmode
//
//  Created by N-Pex on 2023-02-27.
//

import SwiftUI
import Foundation
import LibProofMode
import UniformTypeIdentifiers

struct ActivityLogHeader: Codable {
    var version: Int
    
    enum CodingKeys: String, CodingKey {
        case version
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: CodingKeys.version)
    }
    
    init(version: Int) {
        self.version = version
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.version = try container.decode(Int.self, forKey: CodingKeys.version)
    }
}

struct Activity: Identifiable, Codable, Equatable {
    
    public var id: String
    
    var type: ActivityType
    var startTime: Date
    
    enum CodingKeys: String, CodingKey {
        case id, type, startTime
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
    }
}

enum ActivityType: Codable {
    case mediaCaptured(items: [CameraItem])
    case mediaImported(items: [CameraItem])
    case mediaShared(items: [CameraItem], fileName: String)
    case publicKeyShared(key: String)
    
    enum CodingKeys: String, CodingKey {
        case capture, mediaImport, mediaShare, publicKeyShare
    }

    enum MediaShareCodingKeys: String, CodingKey {
        case items, filename, importedItems
    }

    enum KeyShareCodingKeys: String, CodingKey {
        case publicKey
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let capturedItems = try? container.decode([CameraItem].self, forKey: CodingKeys.capture) {
            self = .mediaCaptured(items: capturedItems)
            return
        }
        if let importedItems = try? container.decode([CameraItem].self, forKey: CodingKeys.mediaImport) {
            self = .mediaImported(items: importedItems)
            return
        }
        if let shareContainer = try? container.nestedContainer(keyedBy: MediaShareCodingKeys.self, forKey: CodingKeys.mediaShare) {
            let sharedItems = try shareContainer.decode([CameraItem].self, forKey: MediaShareCodingKeys.items)
            let fileName = try shareContainer.decode(String.self, forKey: MediaShareCodingKeys.filename)
            self = .mediaShared(items: sharedItems, fileName: fileName)
            return
        }
        if let shareContainer = try? container.nestedContainer(keyedBy: KeyShareCodingKeys.self, forKey: CodingKeys.publicKeyShare) {
            let publicKey = try shareContainer.decode(String.self, forKey: KeyShareCodingKeys.publicKey)
            self = .publicKeyShared(key: publicKey)
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    public func encode(to encoder: Encoder) throws {
        switch (self) {
        case .mediaCaptured(items: let items):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(items, forKey: CodingKeys.capture)
        case .mediaImported(items: let items):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(items, forKey: CodingKeys.mediaImport)
        case .mediaShared(items: let items, fileName: let fileName):
            var container = encoder.container(keyedBy: CodingKeys.self)
            var shareContainer = container.nestedContainer(keyedBy: MediaShareCodingKeys.self, forKey: CodingKeys.mediaShare)
            try shareContainer.encode(items, forKey: MediaShareCodingKeys.items)
            try shareContainer.encode(fileName, forKey: MediaShareCodingKeys.filename)
        case .publicKeyShared(key: let publicKey):
            var container = encoder.container(keyedBy: CodingKeys.self)
            var shareContainer = container.nestedContainer(keyedBy: KeyShareCodingKeys.self, forKey: CodingKeys.publicKeyShare)
            try shareContainer.encode(publicKey, forKey: KeyShareCodingKeys.publicKey)
        }
    }
}

public enum ActivityError: Error {
    case failedToDecodeActivity
    case failedToWriteActivityLog(error: String)
}

extension CodingUserInfoKey {
    static var fileVersion = CodingUserInfoKey(rawValue: "fileVersion")
}

class ActivitiesJSONDecoder: JSONDecoder {
    override init() {
        super.init()
    }
    
    var fileVersion: Int {
        get {
            if let key = CodingUserInfoKey.fileVersion {
                return self.userInfo[key] as? Int ?? 0
            }
            return 0
        }
        set(value) {
            if let key = CodingUserInfoKey.fileVersion {
                self.userInfo[key] = value
            }
        }
    }
}

class Activities: ObservableObject {
    static let shared = Activities()
    static let currentFileVersion: Int = 1
    
    @Published var loaded = false
    @Published var activities: [Activity] = []
    var lastModifiedDate: Date = Date.now
    
    init() {
        if EnvironmentValues.gIsPreview {
            var items: [CameraItem] = []
            if let data = UIImage(named: "img_home-off")?.pngData() {
                items.append(CameraItem(nil, mediaData: data, mediaType: UTType.image))
            }
            if let data = UIImage(named: "img_home-on")?.pngData() {
                items.append(CameraItem(nil, mediaData: data, mediaType: UTType.image))
            }
            activities.append(Activity(type: .mediaCaptured(items: items), startTime: Date.now))
            //activities.append(Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now))
        }
    }
    
    func getDocumentsDirectory() -> URL {
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.org.witness.proofmode.ios")
         ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    func load() {
//        let fileManager = FileManager.default
//        let documentsURL = getDocumentsDirectory()
//        do {
//            let fileURLs = try fileManager.contentsOfDirectory(at: documentsURL, includingPropertiesForKeys: nil)
//            print("Files \(fileURLs)")
//            // process files
//        } catch {
//            print("Error while enumerating files \(documentsURL.path): \(error.localizedDescription)")
//        }
//
//        let logData = try? String(contentsOf: getDocumentsDirectory().appendingPathComponent("activities.log"))
//        if let logData = logData {
//            print(logData)
//        }
        
        let lastModified = self.lastModified() ?? Date.now
        guard !loaded || lastModified.distance(to: Date.now) > 0 else { return }
        
        var activities:[Activity] = []
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                self.lastModifiedDate = lastModified
                
                let url = self.getDocumentsDirectory().appendingPathComponent("activities.log")
                let data = try String(contentsOf: url, encoding: .utf8)
                var jsonObjects = data.components(separatedBy: .newlines)
                let decoder = ActivitiesJSONDecoder()
                
                // Try to read header
                var fileVersion = 0
                if let header = jsonObjects.first, let data = header.data(using: .utf8), let activityLogHeader = try? decoder.decode(ActivityLogHeader.self, from: data) {
                    fileVersion = activityLogHeader.version
                    jsonObjects = Array(jsonObjects.dropFirst(1))
                }
                
                if fileVersion != Activities.currentFileVersion {
                    print("Migration needed")
                }
                decoder.fileVersion = fileVersion
                
                jsonObjects.forEach { s in
                    if let data = s.data(using: .utf8) {
                        if let activity = try? decoder.decode(Activity.self, from: data) {
                            activities.append(activity)
                        }
                    }
                }
            } catch {}
            DispatchQueue.main.async {
                self.activities = activities
                self.loaded = true
                print("Loaded \(self.activities.count) activities")
                self.objectWillChange.send()
            }
        }
    }
    
    func saveActivity(activity: Activity) {
        do {
            let encoder = JSONEncoder()
            let encoded = try encoder.encode(activity)
            if let encodedString = String(data: encoded, encoding: .utf8) {
                let url = getDocumentsDirectory().appendingPathComponent("activities.log")
                if !((try? url.checkResourceIsReachable()) ?? false), let headerEncoded = try? encoder.encode(ActivityLogHeader(version: Activities.currentFileVersion)), let headerString = String(data: headerEncoded, encoding: .utf8) {
                    try (headerString + "\n").appendToFile(url: url)
                }
                try (encodedString + "\n").appendToFile(url: url)
                self.lastModifiedDate = Date.now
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
    private func consolidate(activities: [Activity]) -> [Activity] {
        var updatedActivities: [Activity] = []
        
        func isSameDay(date1: Date, date2: Date) -> Bool {
            let diff = Calendar.current.dateComponents([.day], from: date1, to: date2)
            if diff.day == 0 {
                return true
            } else {
                return false
            }
        }
        
        activities.forEach { activity in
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
                                updatedActivity.id = activity.id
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
        return updatedActivities
    }
    
    var activitiesGroupedForDisplay: [Activity] {
        get {
            return self.consolidate(activities: self.activities)
        }
    }
    
    func getAllCapturedAndImportedItems() -> [CameraItem] {
        // TODO - cache
        self.activities.reduce([], { partialResult, a in
            switch a.type {
            case .mediaCaptured(let items):
                return partialResult + items
            case .mediaImported(let items):
                // We might have imported same media earlier, so filter so there is only one!
                return partialResult + items.filter({ ci in
                    !partialResult.contains(where: { c in
                        c.localAssetIdentifier != nil && c.localAssetIdentifier == ci.localAssetIdentifier
                    })
                })
            case .mediaShared(items: _, fileName: _):
                return partialResult
            default: return partialResult
            }
        })
        // Remove deleted
        .filter({ item in
            if case .deleted(_) = item.state { return false }
            else { return true }
        })
    }
    
    private func lastModified() -> Date? {
        let url = getDocumentsDirectory().appendingPathComponent("activities.log")
        do {
            let attr = try FileManager.default.attributesOfItem(atPath: url.path)
            return attr[FileAttributeKey.modificationDate] as? Date
        } catch {
            return nil
        }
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
