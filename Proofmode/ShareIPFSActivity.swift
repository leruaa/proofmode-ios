//
//  ShareIPFSActivity.swift
//  Proofmode
//
//  Created by N-Pex on 2022-08-02.
//

import UIKit
import SwiftUI

extension UIActivity.ActivityType {
    public static let shareIPFS = UIActivity.ActivityType(rawValue: "share_via_ipfs")
}

// MARK: - UIActivity
final class ShareIPFSActivity: UIActivity {
    
    var envObj:EnvironmentObject<CurrentScreen>
    var items: [Any] = []
    init(binding: EnvironmentObject<CurrentScreen>) {
        self.envObj = binding
        super.init()
    }
    override class var activityCategory: Category { return .share }

    override var activityType:  ActivityType? { return .shareIPFS }
    override var activityTitle: String? { return "Share via IPFS" }
    override var activityImage: UIImage? { return nil }

    override var activityViewController: UIViewController? {
        let vc = UIHostingController(rootView: ShareIPFSView(onDone: {
            print("Ok, done")
            self.activityDidFinish(true)
        }, items: self.items))
        let navVC = UINavigationController(rootViewController: vc)
        navVC.modalPresentationStyle = .fullScreen
        return navVC
    }

    override func prepare(withActivityItems activityItems: [Any]) {
        self.items = activityItems
    }
    
//    override func perform() {
//        self.activityDidFinish(true)
//    }
    
    override func canPerform(withActivityItems activityItems: [Any]) -> Bool {
        return true
    }
}
