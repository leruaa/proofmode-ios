//
//  SingleAssetView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-20.
//

import SwiftUI
import Photos
import CoreLocation
import LibProofMode

private let metadataIconSize = CGFloat(27)

struct SingleAssetView_Previews: PreviewProvider {
    static var previews: some View {
        let settings = Settings.shared
        settings.onboarded = true
        settings.isOn = true
        let cameraItems = CameraItems(cameraItems: [])
        
        return Group {
            ContentView().environmentObject(settings).environmentObject(MediaItemCollection(mediaItems:[]))
                .environmentObject(cameraItems)
            SingleAssetView(allAssets: Activities.shared.getAllCapturedAndImportedItems(), selectedIndex: 1)
                .previewLayout(.sizeThatFits)
        }
    }
}

struct SingleAssetView: View {
    @Environment(\.isPreview) var isPreview
    @Environment(\.onBundleItems) var onBundleItems
    @Environment(\.onC2PAShareItems) var onC2PAShareItems
    
    @State var allAssets: [CameraItem] = []
    @State var selectedAssets: [CameraItem] = []
    @State var selectedAsset: CameraItem? = nil
    @State var selectedIndex: Int = 0
    @State var selectedIndexAnimated: CGFloat = 0
    @State var selectionMode: Bool = false
    @State var itemSizeMultiplier: CGFloat = 1.0
    @State var showMetadata: Bool = false
    @State var metadataOpacity: CGFloat = 0
    @State var showShareOptions: Bool = false
    @State var showC2PAWarning: Bool = false
    
    var body: some View {
        GeometryReader { geo in
            let topHeight = geo.size.height - 64
            VStack() {
                ZStack(alignment: .topLeading) {
                    itemView()
                        .frame(height: topHeight / 2 + (1 - metadataOpacity) * ((topHeight / 2 - 74)))
                    
                    // Swipe up/down to enter/leave metadata mode
                        .modifier(DragGestureViewModifier(
                            highPriority: true,
                            onUpdate: { val in
                                metadataOpacity = max(min(1.0, (showMetadata ? 1 : 0) - (val.translation.height / (geo.size.height / 3))), 0)
                            },
                            onEnd: { maybeVal in
                                withAnimation(.spring()) {
                                    if metadataOpacity > 0.2 && !showMetadata {
                                        showMetadata = true
                                    } else if metadataOpacity < 0.8 && showMetadata {
                                        showMetadata = false
                                    }
                                    metadataOpacity = showMetadata ? 1 : 0
                                }
                            }))
                    
                    VStack {
                        Spacer()
                        AssetMetadataView(asset: $selectedAsset)
                            .opacity(metadataOpacity)
                            .frame(width: geo.size.width, height: topHeight / 2)
                    }
                    
                    VStack {
                        Spacer()
                        previewsView(geo: geo)
                            .offset(x: 0, y: metadataOpacity * 64)
                            .opacity(1 - metadataOpacity)
                            .frame(height: 64)
                    }
                    
                    if selectedAssets.count > 0 {
                        selectionHeaderView()
                    }
                }.frame(height: topHeight)
                
                HStack {
                    Spacer()
                    Button(action: {
                        self.showShareOptions = true
                    }) {
                        Image(systemName: "square.and.arrow.up").resizable().scaledToFit().frame(width: 24, height: 24)
                    }
                    Spacer()
                }
                .padding(20)
                .frame(height: 64)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .onChange(of: selectionMode) { val in
                withAnimation {
                    itemSizeMultiplier = val ? 0.7 : 1.0
                }
            }
            .onChange(of: selectedAssets) { val in
                selectionMode = val.count > 0
            }
            .task(id: selectedIndex, {
                if selectedIndex >= 0 && selectedIndex < allAssets.count {
                    selectedAsset = allAssets[selectedIndex]
                } else {
                    selectedAsset = nil
                }
            })
            .confirmationDialog("", isPresented: $showShareOptions, titleVisibility: .hidden) {
                Button("Share Proof Zip") {
                    withAnimation {
                        if selectedAssets.count == 0, let selectedAsset = selectedAsset {
                            selectedAssets = [selectedAsset]
                        }
                        if selectedAssets.count > 0 {
                            self.onBundleItems?(selectedAssets)
                        }
                    }
                }
                
                Button("Add Content Credentials") {
                    self.showC2PAWarning = true
                }
            }
            .confirmationDialog("Share with ProofSign cloud service to add Content Credentials (C2PA) to this photo?", isPresented: $showC2PAWarning, titleVisibility: .visible) {
                Button("OK") {
                    withAnimation {
                        if selectedAssets.count == 0, let selectedAsset = selectedAsset {
                            selectedAssets = [selectedAsset]
                        }
                        if selectedAssets.count > 0 {
                            self.onC2PAShareItems?(selectedAssets)
                        }
                    }
                }
                
                Button("Cancel", role: .cancel) {
                }
            }
        }
        .navigationTitle(selectedAsset?.asset?.creationDate?.formatted(.dateTime.day().month().year()) ?? "")
        .navigationBarItems(trailing: navigationButtonRight())
        .navigationBarTitleDisplayMode(.automatic)
    }
    
    private func itemId(_ index: Int) -> String {
        if index >= 0, index < self.allAssets.count {
            return "list_item_\(self.allAssets[index].uniqueIdentifier)"
        }
        return "\(index)"
    }
    
    private func selectionHeaderView() -> some View {
        return GeometryReader { geo in
            VStack {
                HStack(alignment: .top,spacing: 10) {
                    if let item = self.selectedAssets.first {
                        AssetView(asset: item, cornerRadius: 4)
                            .frame(width: 54, height: 54)
                    }
                    Text("\(selectedAssets.count) Items Selected")
                    Spacer()
                    Button(action: {
                        selectedAssets = []
                    }) {
                        Image("ic_dismiss")
                            .resizable()
                            .tint(nil)
                            .frame(width: 30, height: 30)
                    }
                }
                .padding(8)
                
                Divider()
            }
            .frame(maxWidth: .infinity)
        }
    }
    
    private func itemView() -> some View {
        return GeometryReader { geo in
            let itemWidth: CGFloat = itemSizeMultiplier * geo.size.width
            let itemWidthPlusMargin: CGFloat = itemWidth + 20.0
            let numItems: Int = 5
            let idxSelected: Int = Int((numItems - 1) / 2)
            let items: [(Int, Int, String)] = Array(0..<numItems).map { e in
                return (e, e + selectedIndex - idxSelected, itemId(e + selectedIndex - idxSelected))
            }
            let selectedItemOffset: CGFloat = (CGFloat(idxSelected) * itemWidthPlusMargin) - (geo.size.width - itemWidth) / 2
            let partialItem: CGFloat = CGFloat(selectedIndex) - selectedIndexAnimated
            let offsetX: CGFloat = itemWidthPlusMargin * partialItem - selectedItemOffset

                HStack(alignment: .top, spacing: 20) {
                    ForEach(items, id: \.2) { tuple in
                        let delta = idxSelected - tuple.0
                        let idxThis = selectedIndex - delta
                        if idxThis >= 0 && idxThis < allAssets.count {
                            let item = allAssets[idxThis]
                            
                            let longPress = LongPressGesture().onEnded { _ in
                                if selectedAssets.count == 0 {
                                    selectedAssets.append(item)
                                }
                            }
                            let tap = TapGesture().onEnded { _ in
                                if let index = selectedAssets.firstIndex(of: item) {
                                    selectedAssets.remove(at: index)
                                } else if selectedAssets.count > 0 {
                                    selectedAssets.append(item)
                                }
                            }
                            
                            AssetView(asset: item, corners: [], contain: true, selectionVisualization: .checkmark)
                                .frame(width: itemWidth)
                                .id(item.uniqueIdentifier)
                                .highPriorityGesture(tap.simultaneously(with: longPress))
                                .environment(\.selectedAssets, self.selectedAssets)
                        } else {
                            // An empty placeholder to avoid special offset calculations etc
                            //
                            Color.clear
                                .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
                        }
                    }
                }
                .offset(x: offsetX)
            .modifier(DragGestureViewModifier(
                highPriority: false,
                onUpdate: { val in
                    let offset: CGFloat = val.location.x - val.startLocation.x
                    let partialIndex: CGFloat = offset / itemWidthPlusMargin
                    selectedIndexAnimated = CGFloat(selectedIndex) - partialIndex
                },
                onEnd: { maybeVal in
                    if let val = maybeVal {
                        let offset: CGFloat = val.location.x - val.startLocation.x
                        let partialIndex: CGFloat = offset / itemWidthPlusMargin
                        selectedIndexAnimated = CGFloat(selectedIndex) - partialIndex
                        
                        if offset > 50 && selectedIndex > 0 {
                            selectedIndex = selectedIndex - 1
                        } else if offset < -50 && selectedIndex < (allAssets.count - 1) {
                            selectedIndex = selectedIndex + 1
                        }
                        withAnimation(.spring()) {
                            selectedIndexAnimated = CGFloat(selectedIndex)
                        }
                    }
                }))
            .highPriorityGesture(TapGesture(), including: .subviews)
        }
    }
    
    private func previewsView(geo: GeometryProxy) -> some View {
        return ScrollViewReader { scrollView in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(allAssets.enumerated()), id: \.element.uniqueIdentifier) { index, item in
                        HStack(spacing: 0) {
                            if index == selectedIndex {
                                Color.white.frame(width: 8)
                            }
                            AssetView(asset: item, corners: [])
                                .frame(width: 40, height: 64)
                                .id(item.uniqueIdentifier)
                                .highPriorityGesture(TapGesture()
                                    .onEnded {
                                        self.selectedIndex = index
                                        self.selectedIndexAnimated = CGFloat(index)
                                    }
                                )
                            if index == selectedIndex {
                                Color.white.frame(width: 8)
                            }
                        }
                    }
                }
            }
            .onChange(of: selectedIndex) { newValue in
                // Scroll to current item
                if newValue >= 0 && newValue < allAssets.count {
                    scrollView.scrollTo(allAssets[newValue].uniqueIdentifier, anchor: .center)
                }
            }
            .onAppear {
                if selectedIndex >= 0 && selectedIndex < allAssets.count {
                    scrollView.scrollTo(allAssets[selectedIndex].uniqueIdentifier, anchor: .center)
                }
            }
        }
    }
    
    private func navigationButtonRight() -> some View {
        return Button(action: {
            withAnimation {
                showMetadata = !showMetadata
                metadataOpacity = showMetadata ? 1.0 : 0.0
            }
        }) {
            Image(systemName: showMetadata ? "info.circle.fill" : "info.circle")
        }
    }
}

struct AssetMetadataView: View {
    @Binding var asset: CameraItem?
    @State var proofData: [String: String]?
    @State var locationDisplayName: String = ""
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            Group {
                VStack(alignment: .leading) {
                    displayDate()
                    metaLocation()
                    metaDevice()
                    metaConnection()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .task(id: asset) {
            update()
        }
    }
    
    private func displayDate() -> some View {
        return HStack {
            if let asset = asset, let date = asset.creationDate {
                Text(date.metadataDateTime())
                Text(date.metadataDateDate()).fontWeight(.bold)
            }
        }
    }
    
    private func metaLocation() -> AnyView {
        if let proofData = proofData,
            let latVal = proofData["Location.Latitude"],
            let lat = Float(latVal),
            let lonVal = proofData["Location.Longitude"],
            let lon = Float(lonVal)
        {
            return metadataView("ic_location", title: "", text: "\(String(format:"%.1f", lat)) lat, \(String(format:"%.1f", lon)) long")
        } else {
            return AnyView(EmptyView())
        }
    }

    private func metaDevice() -> AnyView {
        if let proofData = proofData
        {
            let hw = proofData["Hardware"] ?? ""
            let man = proofData["Manufacturer"] ?? ""
            let lang = proofData["Language"] ?? ""
            let locale = proofData["Locale"] ?? ""
            return metadataView("ic_device", title: "\(man) \(hw)", text: "\(lang) \((!lang.isEmpty && !locale.isEmpty) ? ", " : "") \(locale)")
        } else {
            return AnyView(EmptyView())
        }
    }

    private func metaConnection() -> AnyView {
        if let proofData = proofData
        {
            let network = proofData["Network"] ?? ""
            let networkType = proofData["NetworkType"] ?? ""
            let cellInfo = proofData["CellInfo"] ?? ""
            return metadataView("ic_connection", title: "\(network) \(networkType)", text: "\(cellInfo)")
        } else {
            return AnyView(EmptyView())
        }
    }
    
    private func metadataView(_ icon: String, title: String, text: String) -> AnyView {
        return AnyView(HStack {
            Image(icon)
                .frame(width: metadataIconSize, height: metadataIconSize).padding(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 8))
            VStack(alignment: .leading) {
                if !title.isEmpty {
                    Text(title).fontWeight(.bold)
                }
                if !text.isEmpty {
                    Text(text)
                }
            }.padding(EdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0))
        })
    }

    
    private func update() {
        if let asset = asset {
            asset.getProofData { proofData in
                self.proofData = proofData
            }
        } else {
            self.proofData = nil
        }
        
        locationDisplayName = ""
        //        if let location = self.asset?.location {
        //            CLGeocoder().reverseGeocodeLocation(location) { placemarks, error in
        //                if error == nil, let placemark = placemarks?.first {
        //                    locationDisplayName = placemark.name ?? placemark.locality ?? placemark.subLocality ?? ""
        //                }
        //            }
        //        }
    }
}
