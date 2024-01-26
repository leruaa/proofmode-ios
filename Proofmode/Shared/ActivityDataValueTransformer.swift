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
            if var encoded = try? encoder.encode(type) {
                var dataType: UInt8 = 0
                if type is ActivityTypeCaptured {
                    dataType = 0
                } else if type is ActivityTypeImported {
                    dataType = 1
                } else if type is ActivityTypeShared {
                    dataType = 2
                } else if type is ActivityTypePublicKeyShared {
                    dataType = 3
                }
                encoded.insert(dataType, at: 0)
                return encoded
            }
        }
        return nil
    }
    
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        print("ReverseTransformValue")
        if var data = value as? Data {
            let dataType = data.popFirst()
            let decoder = JSONDecoder()
            switch dataType {
            case 0:
                if let captured = try? decoder.decode(ActivityTypeCaptured.self, from: data) {
                    print("ReverseTransform done")
                    return captured
                }
            case 1:
                if let imported = try? decoder.decode(ActivityTypeImported.self, from: data) {
                    print("ReverseTransform done")
                    return imported
                }
            case 2:
                if let shared = try? decoder.decode(ActivityTypeShared.self, from: data) {
                    print("ReverseTransform done")
                    return shared
                }
            case 3:
                if let shared = try? decoder.decode(ActivityTypePublicKeyShared.self, from: data) {
                    print("ReverseTransform done")
                    return shared
                }
            default: return nil
            }
        }
        print("ReverseTransform done")
        return nil
    }
    
    static let name = NSValueTransformerName(rawValue: "ActivityTypeTransformer")

    public static func register() {
        let transformer = ActivityTypeTransformer()
        ValueTransformer.setValueTransformer(transformer, forName: name)
    }
}
