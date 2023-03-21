//
//  SingleAssetView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-20.
//

import SwiftUI
import Photos


struct SingleAssetView_Previews: PreviewProvider {
    static var previews: some View {
        SingleAssetView()
        .previewLayout(.sizeThatFits)
    }
}

struct SingleAssetView: View {
    @Environment(\.isPreview) var isPreview
    
    @State var selectedAsset: PreviewableAsset? = nil
    
    var body: some View {
        GeometryReader { geo in
            VStack() {
                Spacer()
                ZStack(alignment: .center) {
                    ZStack(alignment: .center) {
                        if let asset = self.selectedAsset {
                            AssetView(asset: asset, corners: [])
                        }
                    }
                        .frame(width: min(geo.size.width, geo.size.height),height: min(geo.size.width, geo.size.height))
                }
                Spacer()
                Text("Toolbar Here")
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .navigationTitle(selectedAsset?.asset?.creationDate?.formatted(.dateTime.day().month().year()) ?? "")
    }
}
