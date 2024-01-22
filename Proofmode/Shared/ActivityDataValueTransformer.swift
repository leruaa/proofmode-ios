//
//  ActivityDataValueTransformer.swift
//  Proofmode
//
//  Created by N-Pex on 2023-12-08.
//

import CoreData

class ActivityDataController: ObservableObject {
    let container = NSPersistentContainer(name: "ActivityDataModel")

    init() {
        ActivityTypeTransformer.register()
        
        let documentsDirectory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.org.witness.proofmode.ios")
             ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let storeURL = documentsDirectory.appendingPathComponent("proofmode2.sqlite")
        let storeDescription = NSPersistentStoreDescription(url: storeURL)
               
        container.persistentStoreDescriptions = [storeDescription]
        container.loadPersistentStores { description, error in
            if let error = error {
                print("Core Data failed to load: \(error.localizedDescription)")
            }
            
            let managedObjectContext = self.container.viewContext
            let fetchRequest = NSFetchRequest<Activity>(entityName: "Activity")
            let sortDescriptor1 = NSSortDescriptor(key: "startTime", ascending: true)
            fetchRequest.sortDescriptors = [sortDescriptor1]
            DispatchQueue.main.async {
                do {
                    let activities: [Activity] = try managedObjectContext.fetch(fetchRequest)
                    for activity in activities {
                        print("ACT")
                    }
                    
                } catch let error {
                    print(error)
                }
            }
        }
    }
}

@objc(ActivityTypeTransformer)
class ActivityTypeTransformer: ValueTransformer {
    override class func transformedValueClass() -> AnyClass {
        return ActivityType.self
    }
    
    override class func allowsReverseTransformation() -> Bool {
        return true
    }
    
    override func transformedValue(_ value: Any?) -> Any? {
        if let type = value as? ActivityType {
            let encoder = JSONEncoder()
            if let encoded = try? encoder.encode(type) {
                return encoded
            }
        }
        return nil
    }
    
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        if let data = value as? Data {
            let decoder = JSONDecoder()
            if let captured = try? decoder.decode(ActivityTypeCaptured.self, from: data) {
                return captured
            } else if let imported = try? decoder.decode(ActivityTypeImported.self, from: data) {
                return imported
            }
        }
        return nil
    }
    
    static let name = NSValueTransformerName(rawValue: "ActivityTypeTransformer")

    public static func register() {
        let transformer = ActivityTypeTransformer()
        ValueTransformer.setValueTransformer(transformer, forName: name)
    }
}
