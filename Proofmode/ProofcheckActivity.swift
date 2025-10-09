//
//  ProofcheckActivity.swift
//  Proofmode
//
//  Created by N-Pex on 2025-09-25.
//

import UIKit

class ProofcheckActivity: UIActivity {
    static let activityTypeName = "org.proofmode.proofcheckactivity"
    
    var activityTitleString: String
    var activityImageName: String?
    var actionHandler: (() -> Void)?
    
    init(title: String, imageName: String?, handler: (() -> Void)?) {
        self.activityTitleString = title
        self.activityImageName = imageName
        self.actionHandler = handler
        super.init()
    }
    
    // MARK: - UIActivity Overrides
    
    override var activityType: UIActivity.ActivityType? {
        return UIActivity.ActivityType(Self.activityTypeName)
    }
    
    override var activityTitle: String? {
        return activityTitleString
    }
    
    override var activityImage: UIImage? {
        if let activityImageName = activityImageName {
            return UIImage(named: activityImageName)
        }
        return nil
    }
    
    override class var activityCategory: UIActivity.Category {
        return .action
    }
    
    override func canPerform(withActivityItems activityItems: [Any]) -> Bool {
        return true
    }
    
    override func perform() {
        actionHandler?()
        activityDidFinish(true)
    }
}

