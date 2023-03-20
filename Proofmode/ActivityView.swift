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
    let asset: PHAsset
    let loadPreview:( @escaping (UIImage?) -> Void) -> Void

    @Published var thumbnail: UIImage?

    init(asset: PHAsset, loadPreview: @escaping ( @escaping (UIImage?) -> Void) -> Void) {
        self.asset = asset
        self.loadPreview = loadPreview
    }
    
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
    @Environment(\.onAssetTapped) var onAssetTapped: ((PHAsset) -> Void)?
    @Environment(\.onAssetLongTapped) var onAssetLongTapped: ((PHAsset) -> Void)?
    @Environment(\.selectedAssetIdentifiers) var selectedAssetIdenfitiers: [String]
    @ObservedObject var asset: PreviewableAsset
    
    var body: some View {
        if let thumbnail = asset.thumbnail {
            Image(uiImage: thumbnail).resizable().scaledToFill()
                .clipped()
                .onTapGesture {
                    self.onAssetTapped?(self.asset.asset)
                }
                .onLongPressGesture {
                    self.onAssetLongTapped?(self.asset.asset)
                }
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
    var proxy:GeometryProxy
    
    var body: some View {
        LazyHStack(spacing: assetsGutterSize) {
            GeometryReader { gr in
                ZStack(alignment: .center) {
                    AssetView(asset: assets[0])
                }
                .frame(height: gr.size.width)
                .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
            }
            .frame(width: proxy.size.width * 0.5)
            .cornerRadius(assetsCornerRadius)
            .clipped()
            
            GeometryReader { gr in
                ZStack(alignment: .center) {
                    AssetView(asset: assets[1])
                }
                .frame(height: gr.size.width)
                .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
            }
            .frame(width: proxy.size.width * 0.5)
            .cornerRadius(assetsCornerRadius)
            .clipped()
        }
        .frame(width: proxy.size.width, height: 0.5 * proxy.size.width)
    }}

struct ThreeItemsAssetRowView: View {
    @Environment(\.selectedAssetIdentifiers) var selectedAssetIdenfitiers: [String]

    let assets: [PreviewableAsset]
    var proxy:GeometryProxy
    
    var body: some View {
        LazyHStack(spacing: assetsGutterSize) {
            GeometryReader { gr in
                ZStack(alignment: .center) {
                    AssetView(asset: assets[0])
                }
                .frame(height: gr.size.width)
                .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
            }
            .frame(width: proxy.size.width * 0.66)
            .cornerRadius(assetsCornerRadius)
            .clipped()

            VStack() {
                GeometryReader { gr in
                    ZStack(alignment: .center) {
                        AssetView(asset: assets[1])
                    }
                    .frame(height: gr.size.width)
                    .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
                }
                .aspectRatio(1, contentMode: .fit)
                .cornerRadius(assetsCornerRadius)
                .clipped()

                GeometryReader { gr in
                    ZStack(alignment: .center) {
                        AssetView(asset: assets[2])
                    }
                    .frame(height: gr.size.width)
                    .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
                }
                .aspectRatio(1, contentMode: .fit)
                .cornerRadius(assetsCornerRadius)
                .clipped()
            }
        }
        .frame(width: proxy.size.width, height: 0.34 * proxy.size.width * 2)
    }
}

struct FourItemsAssetRowView: View {
    let assets: [PreviewableAsset]
    
    private let threeColumnGrid = [
        GridItem(.flexible(minimum: 40)),
        GridItem(.flexible(minimum: 40)),
        GridItem(.flexible(minimum: 40)),
    ]
    
    var body: some View {
        LazyVGrid(columns: threeColumnGrid, alignment: .center) {
            GeometryReader { gr in
                ZStack(alignment: .center) {
                    AssetView(asset: assets[0])
                }
                .frame(height: gr.size.width)
                .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
            }
            .cornerRadius(assetsCornerRadius)
            .clipped()
            .aspectRatio(1, contentMode: .fit)
            
            GeometryReader { gr in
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
                .frame(height: gr.size.width)
                .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
            }
            .clipped()
            .aspectRatio(1, contentMode: .fit)
            
            
            GeometryReader { gr in
                ZStack(alignment: .center) {
                    AssetView(asset: assets[3])
                }
                .frame(height: gr.size.width)
                .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
            }
            .cornerRadius(assetsCornerRadius)
            .clipped()
            .aspectRatio(1, contentMode: .fit)
        }
        .aspectRatio(1 / 3, contentMode: .fit)
        .clipped()
    }
}

struct MediaCapturedActivityView: View {
    @Environment(\.isPreview) var isPreview

    var proxy:GeometryProxy

    let assetIdentifiers: [String]
    let imageManager: PHCachingImageManager

    @State var dateString: String = ""
    @State var deletedItemsString: String = ""
    @State var rows: [CapturedAssetRow]
    
    func previewableAsset(asset: PHAsset) -> PreviewableAsset {
        if isPreview {
            let names = ["img_home-on", "img_home-off", "ill_tut01", "ill_tut02", "ill_tut03", "ill_tut04"]
            let randomIndex = Int.random(in: 0..<names.count)
            return PreviewableAsset(asset: asset, loadPreview: { callback in
                callback(UIImage(named: names[randomIndex]))
            })
        } else {
            return PreviewableAsset(asset: asset, loadPreview: { callback in
                imageManager.requestImage(for: asset, targetSize: CGSize(width: 300, height: 300), contentMode: .aspectFill, options: nil) { image, result in
                    callback(image)
                }
            })
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Text(dateString)
                .font(.custom(Font.titleFont, size: 21))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 24, leading: 0, bottom: 8, trailing: 0))

            if deletedItemsString != "" {
                Text(deletedItemsString)
                    .font(.custom(Font.bodyFont, size: 18))
                    .fontWeight(.bold)
                    .foregroundColor(Color("colorDarkGray"))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            }
            
            LazyVStack(spacing: assetsGutterSize) {
                
                ForEach((0..<rows.count), id: \.self) { index in
                    switch rows[index] {
                    case .oneItem(let asset):
                        OneItemAssetRowView(asset: asset)
                    case .twoItems(let assets):
                        TwoItemsAssetRowView(assets: assets, proxy: proxy)
                    case .threeItems(let assets):
                        ThreeItemsAssetRowView(assets: assets, proxy: proxy)
                    case .fourItems(let assets):
                        FourItemsAssetRowView(assets: assets)
                    }
                }
            }
        }
        .onAppear {
            let results = PHAsset.fetchAssets(withLocalIdentifiers: assetIdentifiers, options: nil)

            
            // Set the title date string
            if let firstAsset = results.firstObject, let date = firstAsset.creationDate {
                dateString = date.formatted(.dateTime.day().month().year())
            }
            
            // Check if items were removed from library
            if results.count != assetIdentifiers.count {
                deletedItemsString = "\(assetIdentifiers.count - results.count) items were deleted"
            }

            
            var array: [PreviewableAsset] = []
            results.enumerateObjects { asset, index, stop in
                array.append(previewableAsset(asset: asset))
            }
            
            if isPreview {
                dateString = Date.now.formatted(.dateTime.day().month().year())
                array = (Array(0...18).map({ _ in previewableAsset(asset: PHAsset())}))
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
    var proxy:GeometryProxy
    @State var thumbnail: UIImage?
    
    var body: some View {
        switch activity.type {
        case .mediaCaptured(mediaAssetIdentifiers: let assetIdentifiers):
            MediaCapturedActivityView(proxy: proxy, assetIdentifiers: assetIdentifiers, imageManager: imageManager, rows: [])
        case .mediaShared(hash: let hash):
            Text("Media shared \(hash)")
        }
    }
}

struct ActivitiesView_Previews: PreviewProvider {
    static var previews: some View {
        let imageManager = PHCachingImageManager()
        
//        Group {
//            GeometryReader { proxy in
//                ActivityView(activity: Activity(id: "1", type: .mediaCaptured(mediaAssetIdentifiers: ["12","23"]), startTime: Date.now), imageManager: imageManager, proxy: proxy)
//                ActivityView(activity: Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now), imageManager: imageManager, proxy: proxy)
//            }
//        }
        ActivitiesView()
        .previewLayout(.sizeThatFits)
    }
}

struct ActivitiesView: View {
    @Environment(\.isPreview) var isPreview
    @ObservedObject private var activities: Activities = Activities.shared
    
    var onCameraButton: (() -> Void)?
    
    let imageManager = PHCachingImageManager()
    
    func getSafeAreaTop()->CGFloat{
            let keyWindow = UIApplication.shared.connectedScenes
                .filter({$0.activationState == .foregroundActive})
                .map({$0 as? UIWindowScene})
                .compactMap({$0})
                .first?.windows
                .filter({$0.isKeyWindow}).first
            return keyWindow?.safeAreaInsets.top ?? 0
        }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                Text("Activities")
                    .font(.custom(Font.titleFont, size: 25))
                    .fontWeight(.bold)
                    .foregroundColor(Color("colorDarkGray"))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                //.padding(EdgeInsets(top: getSafeAreaTop(), leading: 0, bottom: 8, trailing: 0))
                
                Button(action: {
                    self.onCameraButton?()
                }) {
                    Image("ic_cam_photo")
                        .resizable()
                        .frame(width: 32, height: 32)
                        .foregroundColor(Color.black)
                        .clipped()
                }
            }
            
            GeometryReader { geometry in
            ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(activities.activities) { item in
                            ActivityView(activity: item, imageManager: imageManager, proxy: geometry)
                        }
                    }
                }
            }
        }
        .padding()
            .onAppear(perform: {
                
                if isPreview {
                    Activities.shared.activities.append(Activity(id: "1", type: .mediaCaptured(mediaAssetIdentifiers: ["12","23"]), startTime: Date.now))
                    Activities.shared.activities.append(Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now))
                }
                //        Group {
                //            GeometryReader { proxy in
                //                ActivityView(activity: , imageManager: imageManager, proxy: proxy)
                //                ActivityView(activity: Activity(id: "2", type: .mediaShared(hash: "23"), startTime: Date.now), imageManager: imageManager, proxy: proxy)
                //            }
                //        }
                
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
                print("Loaded \(self.activities.activities.count) activities")
                //                self.activities.objectWillChange.send()
            })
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
///
private struct OnAssetTappedEnvironmentKey: EnvironmentKey {
    static let defaultValue: ((PHAsset) -> Void)? = nil
}

private struct OnAssetLongTappedEnvironmentKey: EnvironmentKey {
    static let defaultValue: ((PHAsset) -> Void)? = nil
}

private struct SelectedAssetIdentifiersEnvironmentKey: EnvironmentKey {
    static let defaultValue: [String] = []
}

extension EnvironmentValues {
    var selectedAssetIdentifiers: [String] {
        get { self[SelectedAssetIdentifiersEnvironmentKey.self] }
        set { self[SelectedAssetIdentifiersEnvironmentKey.self] = newValue }
    }
    
    var onAssetTapped: ((PHAsset) -> Void)? {
        get { self[OnAssetTappedEnvironmentKey.self] }
        set { self[OnAssetTappedEnvironmentKey.self] = newValue }
    }
    
    var onAssetLongTapped: ((PHAsset) -> Void)? {
        get { self[OnAssetLongTappedEnvironmentKey.self] }
        set { self[OnAssetLongTappedEnvironmentKey.self] = newValue }
    }
}
