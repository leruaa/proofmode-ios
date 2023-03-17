//
//  ActivityView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-02-24.
//

import SwiftUI
import Photos

private let assetsGutterSize = CGFloat(10)
private let assetsCornerRadius = CGFloat(20)
private let assetsBackground = Color.black.opacity(0.1)

class PreviewableAsset: ObservableObject {
    init(loadPreview: @escaping ( @escaping (UIImage?) -> Void) -> Void) {
        self.loadPreview = loadPreview
    }
    let loadPreview:( @escaping (UIImage?) -> Void) -> Void
    @Published var thumbnail: UIImage?
    
    func load() {
        loadPreview({ image in
            self.thumbnail = image
            self.objectWillChange.send()
        })
    }
}

enum CapturedAssetRow {
    case oneItem(asset: PreviewableAsset)
    case twoItems(assets: [PreviewableAsset])
    case threeItems(assets: [PreviewableAsset])
    case fourItems(assets: [PreviewableAsset])
}

struct AssetView: View {
    @ObservedObject var asset: PreviewableAsset
    
    var body: some View {
        if let thumbnail = asset.thumbnail {
            Image(uiImage: thumbnail).resizable().scaledToFill().clipped()
        } else {
            ProgressView()
                .onAppear {
                    asset.load()
                }
        }
    }
}


struct OneItemAssetRowView: View {
    let asset: PreviewableAsset
    
    var body: some View {
        HStack (spacing: 0) {
            ZStack(alignment: .center) {
                AssetView(asset: asset)
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(assetsBackground)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(CGSize(width: 16, height: 9), contentMode: .fit)
        .clipped()
        .cornerRadius(assetsCornerRadius)
    }
}

struct TwoItemsAssetRowView: View {
    let assets: [PreviewableAsset]
    
    var body: some View {
        HStack (spacing: assetsGutterSize) {
            ZStack(alignment: .center) {
                AssetView(asset: assets[0])
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(assetsBackground)
            .cornerRadius(assetsCornerRadius)
            ZStack(alignment: .center) {
                AssetView(asset: assets[1])
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(assetsBackground)
            .cornerRadius(assetsCornerRadius)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(CGSize(width: 16, height: 9), contentMode: .fit)
        .clipped()
    }
}

struct ThreeItemsAssetRowView: View {
    let assets: [PreviewableAsset]
    
    var body: some View {
        GeometryReader { geo in
            HStack (spacing: assetsGutterSize) {
                ZStack(alignment: .center) {
                    AssetView(asset: assets[0])
                }
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .frame(width: geo.size.width * 0.66)
                .background(assetsBackground)
                .cornerRadius(assetsCornerRadius)
                VStack(spacing: assetsGutterSize) {
                    ZStack(alignment: .center) {
                        AssetView(asset: assets[1])
                    }
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                    .background(assetsBackground)
                    .cornerRadius(assetsCornerRadius)
                    ZStack(alignment: .center) {
                        AssetView(asset: assets[2])
                    }
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                    .background(assetsBackground)
                    .cornerRadius(assetsCornerRadius)
                }
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(CGSize(width: 16, height: 9), contentMode: .fill)
        .clipped()
    }
}

struct FourItemsAssetRowView: View {
    let assets: [PreviewableAsset]
    
    var body: some View {
        HStack (spacing: assetsGutterSize) {
            ZStack(alignment: .center) {
                AssetView(asset: assets[0])
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(assetsBackground)
            .cornerRadius(assetsCornerRadius)
            
            VStack(spacing: assetsGutterSize / 2) {
                ZStack(alignment: .center) {
                    AssetView(asset: assets[1])
                }
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .background(assetsBackground)
                .cornerRadius(assetsCornerRadius, corners: [.topLeft, .topRight])
                ZStack(alignment: .center) {
                    AssetView(asset: assets[2])
                }
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .background(assetsBackground)
                .cornerRadius(assetsCornerRadius, corners: [.bottomLeft, .bottomRight])
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            
            
            ZStack(alignment: .center) {
                AssetView(asset: assets[3])
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(assetsBackground)
            .cornerRadius(assetsCornerRadius)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(CGSize(width: 32, height: 9), contentMode: .fit)
        .clipped()
    }
}

struct MediaCapturedActivityView: View {
    @Environment(\.isPreview) var isPreview
    
    let assetIdentifiers: [String]
    let imageManager: PHCachingImageManager

    @State var rows: [CapturedAssetRow]
    
    func previewableAsset(asset: PHAsset) -> PreviewableAsset {
        if isPreview {
            let names = ["img_home-on", "img_home-off", "ill_tut01", "ill_tut02", "ill_tut03", "ill_tut04"]
            let randomIndex = Int.random(in: 0..<names.count)
            return PreviewableAsset(loadPreview: { callback in
                callback(UIImage(named: names[randomIndex]))
            })
        } else {
            return PreviewableAsset(loadPreview: { callback in
                imageManager.requestImage(for: asset, targetSize: CGSize(width: 300, height: 300), contentMode: .aspectFill, options: nil) { image, result in
                    callback(image)
                }
            })
        }
    }
    
    var body: some View {
        VStack(spacing: assetsGutterSize) {
                ForEach((0..<rows.count), id: \.self) { index in
                    switch rows[index] {
                    case .oneItem(let asset):
                        OneItemAssetRowView(asset: asset)
                    case .twoItems(let assets):
                        TwoItemsAssetRowView(assets: assets)
                    case .threeItems(let assets):
                        ThreeItemsAssetRowView(assets: assets)
                    case .fourItems(let assets):
                        FourItemsAssetRowView(assets: assets)
                    }
            }
        }
        .onAppear {
            let results = PHAsset.fetchAssets(withLocalIdentifiers: assetIdentifiers, options: nil)
            
            var array: [PreviewableAsset] = []
            results.enumerateObjects { asset, index, stop in
                array.append(previewableAsset(asset: asset))
            }
            
            if isPreview {
                array = (Array(0...23).map({ _ in previewableAsset(asset: PHAsset())}))
            }

            // Layout
            self.rows = []
            while (array.count > 0) {
                if array.count >= 7 {
                    self.rows.append(.threeItems(assets: [] + array[0...2]))
                    self.rows.append(.fourItems(assets: [] + array[3...6]))
                    array = [] + array.dropFirst(7)
                } else if array.count >= 3 {
                    self.rows.append(.threeItems(assets: [] + array[0...2]))
                     array = [] + array.dropFirst(3)
                } else if array.count >= 2 {
                    self.rows.append(.twoItems(assets: [] + array[0...1]))
                     array = [] + array.dropFirst(2)
                } else {
                    self.rows.append(.oneItem(asset: array[0]))
                     array = [] + array.dropFirst(1)
                }
            }
        }
        .onDisappear {
            print("RELEASE ALL IMAGES!!!")
        }
        
    }
}

struct ActivityView: View {
    let activity: Activity
    let imageManager: PHCachingImageManager
    @State var thumbnail: UIImage?
    
    var body: some View {
        switch activity.type {
        case .mediaCaptured(mediaAssetIdentifiers: let assetIdentifiers):
            MediaCapturedActivityView(assetIdentifiers: assetIdentifiers, imageManager: imageManager, rows: [])
        case .mediaShared(hash: let hash):
            Text("Media shared \(hash)")
        }
    }
}

struct ActivitiesView_Previews: PreviewProvider {
    static var previews: some View {
        let imageManager = PHCachingImageManager()
        
        Group {
            ActivityView(activity: Activity(id: "1", type: .mediaCaptured(mediaAssetIdentifiers: ["12","23"]), startTime: Date.now), imageManager: imageManager)
            ActivityView(activity: Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now), imageManager: imageManager)
        }
        .previewLayout(.sizeThatFits)
    }
}

struct ActivitiesView: View {
    @ObservedObject private var activities: Activities = Activities.shared
    
    let imageManager = PHCachingImageManager()
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(activities.activities) { item in
                        ActivityView(activity: item, imageManager: imageManager)
                    }
                }
                .padding()
            }
            .onAppear(perform: {
                //                var activities: [Activity] = []
                //
                //                let allPhotosOptions = PHFetchOptions()
                //                allPhotosOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
                //                let allPhotos = PHAsset.fetchAssets(with: allPhotosOptions)
                //                if allPhotos.count > 0 {
                //                    var array: [PHAsset] = []
                //                    allPhotos.enumerateObjects { asset, index, stop in
                //                        if index > 15 {
                //                            stop.pointee = true
                //                            return
                //                        }
                //                        array.append(asset)
                //                        if index == 4 || index == 8 || index == 10 || index == 15 {
                //                            activities.append(Activity(id: array[0].localIdentifier, type: .mediaCaptured(mediaAssetIdentifiers: array.map({$0.localIdentifier})), startTime: array[0].creationDate!))
                //                            activities.append(Activity(id: ("share123" + array.last!.localIdentifier), type: .mediaShared(hash: "123"), startTime: array.last!.creationDate! + 1))
                //                            array = []
                //                        }
                //                    }
                //                }
                //                self.activities.activities = activities
                self.activities.load()
                //                self.activities.objectWillChange.send()
            })
        }
    }
}

extension PHAsset: Identifiable {
    public var id: String {
        get {
            return self.localIdentifier
        }
    }
}

// From here: https://stackoverflow.com/questions/56760335/round-specific-corners-swiftui
//
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape( RoundedCorner(radius: radius, corners: corners) )
    }
}

struct RoundedCorner: Shape {
    
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

///
