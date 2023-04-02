//
//  ShareSheetPopup.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-31.
//

import SwiftUI


struct ShareSheetPopup: View {
    @Binding var itemToShare: ShareItemInfo
    @State var itemFilename: String = ""
    @State var bundledItem: Any? = nil
    
    var body: some View {
        switch itemToShare {
        case .shareNothing:
            EmptyView()

        case .shareMedia(assets: let assets), .shareImportedMedia(assets: let assets):
            if let item = bundledItem {
                ShareSheet(sharedItems: [item]) { success in
                    if success {
                        // Store the share activity to the log
                        var importedItems = false
                        if case .shareImportedMedia(_) = itemToShare {
                            importedItems = true
                        }
                        let activity = Activity(type: .mediaShared(items: assets, fileName: itemFilename, importedItems: importedItems), startTime: Date.now)
                        Activities.shared.addActivity(activity: activity)
                    }
                }
                .withDetents()
            } else {
                BundleItemsView(onBundlingDone: { item, fileName in
                    self.itemFilename = fileName
                    self.bundledItem = item
                }, onBundlingFailed: {
                    // TODO - Close popup?
                })
                    .withDetents()
                    .environment(\.selectedAssets, assets)
            }
            
//        case .shareImportedMedia(assets: let assets):
//            if let item = bundledItem {
//                ShareSheet(sharedItems: [item]) { success in
//                    if success {
//                        // Store the share activity to the log
////                        let activity = Activity(type: .mediaShared(items: assets, fileName: itemFilename), startTime: Date.now)
////                        Activities.shared.addActivity(activity: activity)
//                    }
//                }
//                .withDetents()
//            } else {
//                BundleItemsView(onBundlingDone: { item, fileName in
//                    self.itemFilename = fileName
//                    self.bundledItem = item
//                }, onBundlingFailed: {
//                    // TODO - Close popup?
//                })
//                    .withDetents()
//                    .environment(\.selectedAssets, assets)
//            }
//
        case .sharePublicKey(let item):
            ShareSheet(sharedItems: [item]) { success in
                if success {
                    // Store the share activity to the log
                    let activity = Activity(type: .publicKeyShared(key: item), startTime: Date.now)
                    Activities.shared.addActivity(activity: activity)
                }
            }
                .withDetents()
        }
    }
}

fileprivate extension View {
    @ViewBuilder
    func withDetents() -> some View {
        if #available(iOS 16.0, *) {
            self.presentationDetents([.medium, .fraction(0.4)])
        } else {
            self
        }
    }
}
