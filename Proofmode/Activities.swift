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
import CoreData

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

@objc
final class Activity: NSManagedObject, Identifiable, Codable {
    
    @NSManaged public var id: String
    @NSManaged var type: ActivityType
    @NSManaged var startTime: Date
    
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
    
    override private init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) {
      super.init(entity: entity, insertInto: context)
    }
    
    init(context managedObjectContext: NSManagedObjectContext, type: ActivityType, startTime: Date) {
        guard let entity = NSEntityDescription.entity(forEntityName: "Activity", in: managedObjectContext) else {
            fatalError("Failed to decode Activity")
        }

        super.init(entity: entity, insertInto: managedObjectContext)
        self.id = UUID().uuidString
        self.startTime = startTime
        self.type = type
    }
    
    required init(from decoder: Decoder) throws {
        
        guard let managedObjectKey = CodingUserInfoKey(rawValue: "context"),
              let managedObjectContext = decoder.userInfo[managedObjectKey] as? NSManagedObjectContext,
              let entity = NSEntityDescription.entity(forEntityName: "Activity", in: managedObjectContext) else {
            fatalError("Failed to decode Activity")
        }

        super.init(entity: entity, insertInto: managedObjectContext)
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: CodingKeys.id)
        self.type = try container.decode(ActivityType.self, forKey: CodingKeys.type)
        self.startTime = try container.decode(Date.self, forKey: CodingKeys.startTime)
    }
}

@objc
class ActivityType: NSObject, Codable {
    enum CodingKeys: String, CodingKey {
        case capture, mediaImport, mediaShare, publicKeyShare
    }

    enum MediaShareCodingKeys: String, CodingKey {
        case items, filename, importedItems
    }

    enum KeyShareCodingKeys: String, CodingKey {
        case publicKey
    }
    
    override init() {
        super.init()
    }
    
    required public init(from decoder: Decoder) throws {
        throw ActivityError.failedToDecodeActivity
    }
    
    public func encode(to encoder: Encoder) throws {
        throw ActivityError.failedToDecodeActivity
    }
}

class ActivityTypeCaptured: ActivityType {
    var items: [CameraItem]
    
    init(items: [CameraItem]) {
        self.items = items
        super.init()
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let capturedItems = try? container.decode([CameraItem].self, forKey: CodingKeys.capture) {
            self.items = capturedItems
            super.init()
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    override public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(items, forKey: CodingKeys.capture)
    }
}

class ActivityTypeImported: ActivityType {
    var items: [CameraItem]

    init(items: [CameraItem]) {
        self.items = items
        super.init()
    }

    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let importedItems = try? container.decode([CameraItem].self, forKey: CodingKeys.mediaImport) {
            self.items = importedItems
            super.init()
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    override public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(items, forKey: CodingKeys.mediaImport)
    }
}

class ActivityTypeShared: ActivityType {
    var items: [CameraItem]
    var fileName: String
    
    init(items: [CameraItem], fileName: String) {
        self.items = items
        self.fileName = fileName
        super.init()
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let shareContainer = try? container.nestedContainer(keyedBy: MediaShareCodingKeys.self, forKey: CodingKeys.mediaShare) {
            self.items = try shareContainer.decode([CameraItem].self, forKey: MediaShareCodingKeys.items)
            self.fileName = try shareContainer.decode(String.self, forKey: MediaShareCodingKeys.filename)
            super.init()
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    override public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        var shareContainer = container.nestedContainer(keyedBy: MediaShareCodingKeys.self, forKey: CodingKeys.mediaShare)
        try shareContainer.encode(items, forKey: MediaShareCodingKeys.items)
        try shareContainer.encode(fileName, forKey: MediaShareCodingKeys.filename)
    }
}

class ActivityTypePublicKeyShared: ActivityType {
    var key: String
    
    init(key: String) {
        self.key = key
        super.init()
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let shareContainer = try? container.nestedContainer(keyedBy: KeyShareCodingKeys.self, forKey: CodingKeys.publicKeyShare) {
            self.key = try shareContainer.decode(String.self, forKey: KeyShareCodingKeys.publicKey)
            super.init()
            return
        }
        throw ActivityError.failedToDecodeActivity
    }
    
    override public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        var shareContainer = container.nestedContainer(keyedBy: KeyShareCodingKeys.self, forKey: CodingKeys.publicKeyShare)
        try shareContainer.encode(key, forKey: KeyShareCodingKeys.publicKey)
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
   
    private var activityDataController = ActivityDataController()
    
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
            activities.append(Activities.createActivity(type: ActivityTypeCaptured(items: items), startTime: Date.now))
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
                //self.activities = activities
                self.loaded = true
                print("Loaded \(self.activities.count) activities")
                self.objectWillChange.send()
            }
        }
    }
    
    func saveActivity(activity: Activity) {
//        do {
//            let encoder = JSONEncoder()
//            let encoded = try encoder.encode(activity)
//            if let encodedString = String(data: encoded, encoding: .utf8) {
//                let url = getDocumentsDirectory().appendingPathComponent("activities.log")
//                if !((try? url.checkResourceIsReachable()) ?? false), let headerEncoded = try? encoder.encode(ActivityLogHeader(version: Activities.currentFileVersion)), let headerString = String(data: headerEncoded, encoding: .utf8) {
//                    try (headerString + "\n").appendToFile(url: url)
//                }
//                try (encodedString + "\n").appendToFile(url: url)
//                self.lastModifiedDate = Date.now
//            }
//        } catch {
//            print("Failed to log activity")
//        }
    }
    
    static func createActivity(type: ActivityType, startTime: Date) -> Activity {
        return Activity(context: self.shared.activityDataController.container.viewContext, type: type, startTime: startTime)
    }
    
    func addActivity(activity: Activity) {
        self.saveActivity(activity: activity)
        self.activities.append(activity)
        DispatchQueue.main.async {
            do {
                try self.activityDataController.container.viewContext.save()
            } catch {
                print(error)
            }
        }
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
            if let mediaCaptured = activity.type as? ActivityTypeCaptured {
                if let previous = updatedActivities.last {
                    if let previousCaptured = previous.type as? ActivityTypeCaptured {
                        if isSameDay(date1: activity.startTime, date2: previous.startTime) {
                            // Join them, but only if not from today (for today we keep items separated so you can easily find "photos you just captured".
                            if !activity.startTime.isFromLatestDay() {
                                updatedActivity = Activity(context: self.activityDataController.container.viewContext, type: ActivityTypeCaptured(items: previousCaptured.items + mediaCaptured.items), startTime: activity.startTime)
                                updatedActivity.id = activity.id
                                let _ = updatedActivities.popLast()
                            }
                        }
                    }
                }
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
            if let captured = a.type as? ActivityTypeCaptured {
                return partialResult + captured.items
            } else if let imported = a.type as? ActivityTypeImported {
                // We might have imported same media earlier, so filter so there is only one!
                return partialResult + imported.items.filter({ ci in
                    !partialResult.contains(where: { c in
                        c.localAssetIdentifier != nil && c.localAssetIdentifier == ci.localAssetIdentifier
                    })
                })
            }
            return partialResult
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
