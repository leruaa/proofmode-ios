//
//  ShareSheet.swift
//  Proofmode
//
//  Created by N-Pex on 2020-10-01.
//

import SwiftUI

struct ShareSheet: UIViewControllerRepresentable {
    @Binding  var sharedItems: [Any]?
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<ShareSheet>) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: sharedItems ?? [], applicationActivities: nil)
        return vc
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        
    }
}
