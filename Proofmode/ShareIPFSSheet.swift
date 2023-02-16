//
//  ShareIPFSSheet.swift
//  Proofmode
//
//  Created by N-Pex on 2022-09-20.
//

import SwiftUI

struct ShareIPFSSheet: UIViewControllerRepresentable {
    @EnvironmentObject var currentScreen: CurrentScreen
    @Binding var sharedItems: [Any]?
    let onDone: ShareSheetDoneHandler

    func makeUIViewController(context: UIViewControllerRepresentableContext<ShareIPFSSheet>) -> UINavigationController {
        let vc = UIHostingController(rootView: ShareIPFSView(onDone: {
            onDone(true)
        }, items: sharedItems ?? []))
        let navVC = UINavigationController(rootViewController: vc)
        navVC.modalPresentationStyle = .fullScreen
        return navVC
    }
    
    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {
        uiViewController.modalPresentationStyle = .fullScreen
    }
}
