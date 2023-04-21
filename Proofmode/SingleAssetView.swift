//
//  SingleAssetView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-20.
//

import SwiftUI
import Photos
import CoreLocation

struct SingleAssetView_Previews: PreviewProvider {
    static var previews: some View {
        SingleAssetView(allAssets: Activities.shared.getAllCapturedAndImportedItems(), selectedIndex: 1)
        .previewLayout(.sizeThatFits)
    }
}

struct SingleAssetView: View {
    @Environment(\.isPreview) var isPreview
    @Environment(\.onBundleItems) var onBundleItems
    
    @State var allAssets: [CameraItem] = []
    @State var selectedAssets: [CameraItem] = []
    @State var selectedAsset: CameraItem? = nil
    @State var selectedIndex: Int = 0
    @State var dragOffset: CGFloat = 0
    @State var selectionMode: Bool = false
    @State var itemSizeMultiplier: CGFloat = 1.0
    @State var showMetadata: Bool = true
    
    var body: some View {
        GeometryReader { geo in
            VStack() {
                if !showMetadata {
                    Spacer()
                }
                
                ZStack(alignment: .center) {
                    
                    let itemWidth: CGFloat = itemSizeMultiplier * min(geo.size.width, geo.size.height)
                    let numItems: Int = 5
                    let idxSelected: Int = Int((numItems - 1) / 2)
                    let items: [(Int, Int)] = Array(0..<numItems).map { e in
                        return (e, e + selectedIndex - idxSelected)
                    }
                    let selectedItemOffset: CGFloat = (CGFloat(idxSelected) * (20 + itemWidth)) - (geo.size.width - itemWidth) / 2
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 20) {
                            ForEach(items, id: \.1) { tuple in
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
                                    
                                    ZStack(alignment: .bottomTrailing) {
                                        AssetView(asset: item, corners: [], contain: true)
                                            .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
                                            .id(item.uniqueIdentifier)
                                            .highPriorityGesture(tap.simultaneously(with: longPress))
                                        if selectedAssets.contains(item) {
                                            Image("ic_selected_blue")
                                                .padding(8)
                                        }
                                    }
                                } else {
                                    // An empty placeholder to avoid special offset calculations etc
                                    //
                                    Color.clear
                                        .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
                                }
                            }
                        }
                        .offset(x: dragOffset - selectedItemOffset)
                    }
                    .frame(width: min(geo.size.width, geo.size.height),height: min(geo.size.width, geo.size.height))
                    
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                dragOffset = max(min(selectedIndex == 0 ? 20 : CGFloat.infinity,  val.location.x - val.startLocation.x), selectedIndex >= (allAssets.count - 1) ? -20 : -CGFloat.infinity)
                            }
                            .onEnded { _ in
                                if dragOffset > 50 && selectedIndex > 0 {
                                    selectedIndex = selectedIndex - 1
                                    dragOffset -= itemWidth
                                } else if dragOffset < -50 && selectedIndex < (allAssets.count + 1) {
                                    selectedIndex = selectedIndex + 1
                                    dragOffset += itemWidth
                                }
                                withAnimation(.spring()) {
                                    dragOffset = 0
                                }
                            })
                    .highPriorityGesture(TapGesture(), including: .subviews)
                }

                if showMetadata {
                    AssetMetadataView(asset: $selectedAsset)
                        .frame(width: geo.size.width)
                }
                
                Spacer()
                
                ScrollViewReader { scrollView in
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
                                            }
                                        )
                                    if index == selectedIndex {
                                        Color.white.frame(width: 8)
                                    }
                                }
                            }
                        }
                    }
                    .frame(height: 64)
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
                
                HStack {
                    Button(action: {
                        withAnimation {
                            if selectedAssets.count == 0, let selectedAsset = selectedAsset {
                                selectedAssets = [selectedAsset]
                            }
                            if selectedAssets.count > 0 {
                                self.onBundleItems?(selectedAssets)
                            }
                        }
                    }) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                .padding(20)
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
        }
        .navigationTitle(selectedAsset?.asset?.creationDate?.formatted(.dateTime.day().month().year()) ?? "")
        .navigationBarItems(trailing: navigationButtonRight())
    }
    
    private func navigationButtonRight() -> some View {
        return Button(action: {
            withAnimation {
                showMetadata = !showMetadata
            }
        }) {
            Image(systemName: showMetadata ? "info.circle.fill" : "info.circle")
        }
    }
}

struct AssetMetadataView: View {
    @Binding var asset: CameraItem?
    
    @State var locationDisplayName: String = ""

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            Group {
                VStack(alignment: .leading) {
                    Text("Metadata")
                        .fontWeight(.bold)
                    Text("Location: \(locationDisplayName)")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.yellow)
                VStack(alignment: .leading) {
                    Text("Metadata")
                        .fontWeight(.bold)
                    Text("Location: \(locationDisplayName)")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                    Text("ok")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.green)
            }
        }
        .background(.red)
        .padding(16)
        .task(id: asset) {
            update()
        }
    }
    
    private func update() {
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
