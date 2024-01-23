//
//  ActivityDataValueTransformer.swift
//  Proofmode
//
//  Created by N-Pex on 2023-12-08.
//

import CoreData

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
