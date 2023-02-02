//
//  ShareViewController.swift
//  ShareExtension
//
//  Created by N-Pex on 2023-01-12.
//

import UIKit
import SwiftUI
import UniformTypeIdentifiers
import Photos
import LibProofMode

class ShareViewController: UIViewController {
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        let model = ShareExtensionViewModel()
        model.statusOperation = "Initializing..."
        model.statusText = ""

        let shareExtensionView = ShareExtensionView(vm: model)
        let childView = UIHostingController(rootView: shareExtensionView)
        self.addChild(childView)
        childView.view.frame = self.view.bounds
        self.view.addSubview(childView.view)
        childView.didMove(toParent: self)
        
        let dispatchGroup = DispatchGroup()
                
        var items: [MediaItem] = []
        for item in (extensionContext?.inputItems as? [NSExtensionItem] ?? []) {
            for itemProvider in item.attachments ?? [] {
                if itemProvider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                    dispatchGroup.enter()
                    itemProvider.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { (url, error) in
                        if let shareURL = url as? URL {
                            items.append(MediaItem(mediaUrl: shareURL, mediaType: PHAssetResourceType.photo))
                        }
                        dispatchGroup.leave()
                    }
                } else if itemProvider.hasItemConformingToTypeIdentifier(UTType.video.identifier) {
                    dispatchGroup.enter()
                    itemProvider.loadItem(forTypeIdentifier: UTType.video.identifier, options: nil) { (url, error) in
                        if let shareURL = url as? URL {
                            items.append(MediaItem(mediaUrl: shareURL, mediaType: PHAssetResourceType.video))
                        }
                        dispatchGroup.leave()
                    }
                }
            }
        }

        dispatchGroup.notify(queue: DispatchQueue.global()) {
            DispatchQueue.main.async {
                
                let itemCount = items.count
                var currentItemIndex = 0
                
                model.statusOperation = "Generating proof..."
                model.statusText = "Processed \(currentItemIndex) of \(itemCount) items"
                for item in items {
                    // Don't force proof generation!
                    item.forceGenerateProof = false
                    
                    currentItemIndex += 1
                    Proof.shared.whenDone {
                        model.statusText = "Processing item \(currentItemIndex) of \(itemCount)"
                    }
                    Proof.shared.process(mediaItem: item, options: Settings.shared.toProofGenerationOptions())
                }
                Proof.shared.whenDone {
                    model.statusOperation = "Proof generated"
                    model.statusText = ""
                    model.showSpinner = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: DispatchWorkItem(block: {
                        self.extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
                    }))
                }
            }
        }
    }
}

class ShareExtensionViewModel: ObservableObject {
    @Published var showSpinner = true
    @Published var statusOperation = "Generating proof..."
    @Published var statusText = ""
}

struct ShareExtensionView: View {
    @ObservedObject var vm: ShareExtensionViewModel

    var body: some View {
        VStack {
            if vm.showSpinner {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
                    .padding(EdgeInsets(top: 0, leading: 0, bottom: 20, trailing: 0))
                    .frame(width: 60,height: 60)
                    .scaleEffect(3)
            }
            Text(vm.statusOperation)
                .font(Font.custom(Font.titleFont, size: 20).smallCaps())
                .fontWeight(.bold)
                .foregroundColor(.black)
            Text(vm.statusText)
                .font(Font.custom(Font.titleFont, size: 13))
                .fontWeight(.regular)
                .multilineTextAlignment(.center)
                .foregroundColor(.black)
        }
    }
}

struct ShareExtension_Previews: PreviewProvider {
    static var vm = ShareExtensionViewModel()
    static var previews: some View {
        ShareExtensionView(vm: vm)
    }
}

extension Settings {
    func toProofGenerationOptions() -> ProofGenerationOptions {
        let options = ProofGenerationOptions(showDeviceIds: self.optionPhone, showLocation: self.optionLocation, showMobileNetwork: self.optionNetwork, notarizationProviders: [
            OpenTimestampsNotarizationProvider()
        ])
        return options
    }
}
