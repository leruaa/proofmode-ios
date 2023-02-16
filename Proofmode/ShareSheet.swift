//
//  ShareSheet.swift
//  Proofmode
//
//  Created by N-Pex on 2020-10-01.
//

import SwiftUI

typealias ShareSheetDoneHandler = ((Bool) -> Void)

struct ShareSheet: UIViewControllerRepresentable {
    @EnvironmentObject var currentScreen: CurrentScreen
    @Binding var sharedItems: [Any]?
    let onDone: ShareSheetDoneHandler

    func makeUIViewController(context: UIViewControllerRepresentableContext<ShareSheet>) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: sharedItems ?? [], applicationActivities: []) // ShareIPFSActivity(binding:self._currentScreen)])
        vc.completionWithItemsHandler = onDone
        return vc
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        
    }
    
    func onDone(activityType: UIActivity.ActivityType?, success: Bool, items: [Any]?, error: Error?) -> Void {
        onDone(success)
    }
}
