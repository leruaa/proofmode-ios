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
        SingleAssetView(allAssets: Activities.shared.getAllCapturedItems(), selectedIndex: 1)
        .previewLayout(.sizeThatFits)
    }
}

struct SingleAssetView: View {
    @Environment(\.isPreview) var isPreview
    
    @State var allAssets: [CameraItem] = []
    @State var selectedAssets: [CameraItem] = []
    @State var selectedIndex: Int = 0
    @State var dragOffset: CGFloat = 0
    @State var selectionMode: Bool = false
    @State var itemSizeMultiplier: CGFloat = 1.0
    @State var showShareSheet: Bool = false
    
    var selectedAsset: CameraItem? {
        get {
            if selectedIndex >= 0 && selectedIndex < allAssets.count {
                return allAssets[selectedIndex]
            }
            return nil
        }
    }
    
    var body: some View {
        GeometryReader { geo in
            VStack() {
                Spacer()
                
                ZStack(alignment: .center) {
                    
                    let itemWidth: CGFloat = itemSizeMultiplier * min(geo.size.width, geo.size.height)
                    let numItems: Int = 5
                    let idxSelected: Int = Int((numItems - 1) / 2)
                    let items = Array(0..<numItems).map { e in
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
                                            AssetView(asset: item, corners: [])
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
                }
                
                HStack {
                    Button(action: {
                        withAnimation {
                            if selectedAssets.count == 0, let selectedAsset = selectedAsset {
                                selectedAssets = [selectedAsset]
                            }
                            if selectedAssets.count > 0 {
                                showShareSheet = true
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
            .sheet(isPresented: $showShareSheet) {
                ShareSheetPopup(selectedAssets: self.selectedAssets)
                    .onDisappear {
                        self.selectedAssets = []
                    }
            }
        }
        .navigationTitle(selectedAsset?.asset?.creationDate?.formatted(.dateTime.day().month().year()) ?? "")
    }
}

struct ShareSheetPopup: View {
    @State var selectedAssets: [CameraItem]
    @State var itemToShare: Any? = nil
    @State var itemFilename: String = ""
    
    var body: some View {
        if let itemToShare = itemToShare {
            ShareSheet(sharedItems: [itemToShare]) { success in
                if success {
                    // Store the share activity to the log
                    let activity = Activity(type: .mediaShared(items: selectedAssets, fileName: itemFilename), startTime: Date.now)
                    Activities.shared.addActivity(activity: activity)
                }
            }
                .withDetents()
        } else {
            BundleItemsView(onBundlingDone: { item, fileName in
                self.itemFilename = fileName
                self.itemToShare = item
            }, onBundlingFailed: {
                // TODO - Close popup?
            })
                .withDetents()
                .environment(\.selectedAssets, self.selectedAssets)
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
