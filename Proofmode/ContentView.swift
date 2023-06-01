//
//  ContentView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI
import MobileCoreServices
import Photos
import PhotosUI
import UniformTypeIdentifiers
import LibProofMode
import AppTrackingTransparency
import CameraManager

// TODO - remove
public class MediaItemCollection: ObservableObject {
    init(mediaItems:[MediaItem]) {
        self.mediaItems = mediaItems
    }
    
    // MARK: -
    @Published var mediaItems: [MediaItem]
}

enum ShareItemInfo {
    case shareNothing
    case shareMedia(assets: [CameraItem])
    case sharePublicKey(item: String)
}

struct ContentView: View {
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @EnvironmentObject var settings: Settings
    
    @Environment(\.isPreview) var isPreview
    
    @State private var showSingleAssetView: Bool = false
    @State private var showingMoreView: Bool = false
    
    @State var showCamera:Bool = false {
        didSet {
            if showCamera {
                // Reset when shown
                self.cameraItems.cameraItems = []
                self.selectedAssets = []
            }
        }
    }
    @State var showPhotoPicker: Bool = false
    
    /**
     Whether or not to show share sheet. Do not set this directly, instead use "itemToShare" below. When set to something, the share sheet will be displayed. To remove, set itemToShare to .shareNothing.
     */
    @State var showShareSheet:Bool = false
    @State var itemToShare: ShareItemInfo = .shareNothing {
        didSet {
            DispatchQueue.main.async {
                if case .shareNothing = itemToShare {
                    showShareSheet = false
                } else {
                    showShareSheet = true
                }
            }
        }
    }
    
    @State var showSomeFailedAlert: Bool = false
    @State var showAllFailedAlert: Bool = false
    @State var selectedAsset: CameraItem? = nil
    @State var selectedAssets: [CameraItem] = []
    @State private var dragOffset: CGFloat = 0
    
    var cameraManager =  CameraManagerObserver(cameraManager: OrientationFixedCameraManager())
    var cameraItems = CameraItems(cameraItems: [])
    
    var body: some View {
        if !self.settings.onboarded {
            NavigationView {
                HowItWorksView(onboarding: true)
            }
            .navigationViewStyle(.stack)
        } else {
            NavigationView {
                ZStack(alignment: .topLeading) {
                    GeometryReader { geo in
                        HStack(alignment: .top, spacing: 0) {
                            activitiesView(geo: geo)
                            cameraView(geo: geo)
                        }
                        .offset(x: dragOffset + (self.showCamera ? -geo.size.width : 0))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .preferredColorScheme(self.showCamera ? .dark : .light)
                        .modifier(DragGestureViewModifier(
                            onUpdate: { val in
                                dragOffset = val.translation.width
                                if showCamera {
                                    dragOffset = max(0, dragOffset)
                                } else {
                                    dragOffset = min(0, dragOffset)
                                }
                            },
                            onEnd: {
                                if dragOffset < -50 && !showCamera {
                                    withAnimation {
                                        dragOffset = 0
                                        showCamera = true
                                    }
                                } else if dragOffset > 50 && showCamera {
                                    withAnimation {
                                        dragOffset = 0
                                        showCamera = false
                                    }
                                } else {
                                    withAnimation(.spring()) {
                                        dragOffset = 0
                                    }
                                }
                            }
                        )
                        )
                        .environment(\.onAssetTapped, { asset in
                            if self.selectedAssets.count > 0 {
                                self.toggleAssetSelected(asset)
                            } else {
                                self.selectedAsset = asset
                                self.showSingleAssetView = true
                            }
                        })
                        .environment(\.onAssetLongTapped, { asset in
                            self.toggleAssetSelected(asset)
                        })
                        .environment(\.selectedAssets, self.selectedAssets)
                        
                        NavigationLink(destination: self.singleAssetView, isActive: $showSingleAssetView) {
                            EmptyView()
                        }
                        NavigationLink(destination: MoreView(), isActive: $showingMoreView) {
                            EmptyView()
                        }
                    }
                }
                .navigationBarHidden(true)
                .navigationBarTitle("")
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .navigationViewStyle(.stack)
            }
            
            .environment(\.onShareItem, onShareItem)
            .environment(\.onSharePublicKey, { publicKey in
                itemToShare = .sharePublicKey(item: publicKey)
            })
            .environment(\.onBundleItems, onBundleItems)
            .environment(\.onImportMedia, {
                selectedAssets = []
                self.showPhotoPicker = true
            })
            
            .sheet(isPresented: $showPhotoPicker, onDismiss: {
                showPhotoPicker = false
            }) {
                PhotoPicker(parent: self)
            }
            .sheet(isPresented: $showShareSheet, onDismiss: {
                showShareSheet = false
                selectedAssets = []
            }) {
                ShareSheetPopup(itemToShare: self.$itemToShare)
            }
            
            // Failed to pick ALL items alert
            .alert(
                "Error",
                isPresented: self.$showAllFailedAlert
            ) {
                Button("Cancel") {
                    self.selectedAssets = []
                }
            } message: {
                Text("Failed to load any of the picked items!")
            }
            
            // Failed to pick SOME items alert
            .alert(
                "Warning",
                isPresented: self.$showSomeFailedAlert
            ) {
                Button("OK") {
                    self.finishImportItems(items: self.selectedAssets)
                }
            } message: {
                Text("Only \(self.mediaItems.mediaItems.count) of the picked items could be imported")
            }
            .onChange(of: showCamera) { show in
                if !show, self.cameraManager.processingItems.isEmpty {
                    saveCameraItems()
                }
            }
            .onChange(of: self.cameraManager.processingItems) { newValue in
                if newValue.isEmpty, !self.showCamera {
                    saveCameraItems()
                }
            }
        }
    }
    
    private func activitiesView(geo: GeometryProxy) -> some View {
        return VStack {
            HStack(alignment: .center) {
                Spacer()
                Button(action: { showingMoreView = true }) {
                    Image(systemName: "ellipsis")
                        .frame(width: 32, height: 32)
                        .foregroundColor(Color.black)
                        .clipped()
                }
            }
            .padding()
            .frame(height: 50)
            
            ActivitiesView(onCameraButton: {
                withAnimation {
                    self.showCamera = true
                }
            })
        }
        .background(.white)
        .frame(width: geo.size.width, height: geo.size.height)
        .zIndex(0)
    }
    
    private func cameraView(geo: GeometryProxy) -> some View {
        return ZStack {
            CameraView(cameraManager: self.cameraManager,
                       cameraItems: self.cameraItems,
                       onDone: { _ in
                withAnimation {
                    showCamera = false
                }
            }, onCancel: {
                withAnimation {
                    self.showCamera = false
                }
            })
            .frame(width: geo.size.width, height: geo.size.height)
            
            // This is just a small drag handle running along the left screen edge
            // so that screen swipes back to activity view will work smoothly.
            HStack {
                ZStack {
                }
                .frame(width: 10, height: geo.size.height)
                .background(.black.opacity(0.01))
                Spacer()
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(width: geo.size.width, height: geo.size.height)
        .zIndex(1)
    }
    
    private func saveCameraItems() {
        if cameraItems.cameraItems.count > 0 {
            // Save to activity log
            let activity = Activity(type: .mediaCaptured(items: cameraItems.cameraItems), startTime: Date.now)
            Activities.shared.addActivity(activity: activity)
            cameraItems.cameraItems = []
        }
    }
    
    private func toggleAssetSelected(_ asset: CameraItem) {
        if self.selectedAssets.contains(where: { a in
            a.uniqueIdentifier == asset.uniqueIdentifier
        }) {
            self.selectedAssets.removeAll(where: { a in
                a.uniqueIdentifier == asset.uniqueIdentifier
            })
        } else {
            self.selectedAssets.append(asset)
        }
    }
    
    private func onShareItem(_ item: Any, forAssets assets: [CameraItem]) {
        self.itemToShare = .shareMedia(assets: assets)
    }
    
    private func onBundleItems(_ items: [CameraItem]) {
        self.itemToShare = .shareMedia(assets: items)
    }
    
    private var singleAssetView: some View {
        get {
            let assets = Activities.shared.getAllCapturedAndImportedItems()
            var index = 0
            if let asset = self.selectedAsset {
                index = assets.firstIndex(of: asset) ?? assets.firstIndex(where: { e in
                    return e.localAssetIdentifier == asset.localAssetIdentifier
                }) ?? 0
            }
            return SingleAssetView(allAssets: assets, selectedIndex: index)
        }
    }
    
    private func sharePublicKey() {
        if let publicKeyString = Proof.shared.getPublicKeyString() {
            self.itemToShare = .sharePublicKey(item: publicKeyString)
        }
    }
    
    func showAllItemsFailedAlert() {
        self.showAllFailedAlert = true
    }
    
    func showSomeItemsFailedAlert() {
        self.showSomeFailedAlert = true
    }
    
    func handlePickedItems(items: [CameraItem], pickedItemCount: Int) {
        //self.showPhotoPicker = false
        self.selectedAssets = items
        if items.count != pickedItemCount {
            if items.count == 0 {
                self.showAllItemsFailedAlert()
            } else {
                self.showSomeItemsFailedAlert()
            }
        } else if items.count > 0 {
            self.finishImportItems(items: self.selectedAssets)
        }
    }
    
    func finishImportItems(items: [CameraItem]) {
        // Generate proof for them, if needed!
        let options = Settings.shared.toProofGenerationOptions()
        items.forEach { item in
            item.forceGenerateProof = false
            Proof.shared.process(mediaItem: item, options: options)
        }
        
        // Save to activity log
        let activity = Activity(type: .mediaImported(items: self.selectedAssets), startTime: Date.now)
        Activities.shared.addActivity(activity: activity)
        
        // Reset selection
        self.selectedAssets = []
    }
}

struct NavBarModifier: ViewModifier {
    func body(content: Content) -> some View {
        return content.navigationBarTitle("", displayMode: .inline)
    }
}

extension View {
    func withNavBar(contentView: ContentView) -> some View {
        modifier(NavBarModifier())
    }
}


struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        let settings = Settings.shared
        settings.onboarded = true
        settings.isOn = true
        let cameraItems = CameraItems(cameraItems: [])
        return ContentView().environmentObject(settings).environmentObject(MediaItemCollection(mediaItems:[]))
            .environmentObject(cameraItems)
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    var parent: ContentView?
    @EnvironmentObject<CameraItems> var cameraItems: CameraItems
    @Environment(\.dismiss) var dismiss
    
    func makeCoordinator() -> PhotoPicker.Coordinator {
        return Coordinator(parent: self)
    }
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<PhotoPicker>) -> PHPickerViewController {
        let photoLibrary = PHPhotoLibrary.shared()
        var configuration = PHPickerConfiguration(photoLibrary: photoLibrary)
        configuration.selectionLimit = 10
        configuration.filter = PHPickerFilter.any(of: [PHPickerFilter.images, PHPickerFilter.videos])
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {
        
    }
    
    class Coordinator: NSObject, PHPickerViewControllerDelegate, UINavigationControllerDelegate {
        let parent:PhotoPicker
        
        init(parent:PhotoPicker) {
            self.parent = parent
        }
        
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            let dispatchGroup = DispatchGroup()

            let millisecondsNow = Date.millisecondsNow()
            var index = 0
            var items: [CameraItem] = []

            for pickedItem in results {
                index += 1
                if let localAssetIdentifier = pickedItem.assetIdentifier {
                    dispatchGroup.enter()
                    let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localAssetIdentifier], options: nil)
                    if fetchResult.count > 0 {
                        DispatchQueue.main.async { [ index = index ] in
                            let item = CameraItem("\(millisecondsNow)_\(index)", asset: fetchResult.object(at: 0))
                            items.append(item)
                        }
                        dispatchGroup.leave()
                        continue
                    } else {
                        dispatchGroup.leave()
                    }
                }
                
                // Try to fetch via URL instead
                let itemProvider = pickedItem.itemProvider
                for type in [UTType.data, UTType.image, UTType.video, UTType.livePhoto, UTType.movie] {
                    if itemProvider.hasItemConformingToTypeIdentifier(type.identifier) {
                        dispatchGroup.enter()
                        itemProvider.loadItem(forTypeIdentifier: type.identifier, options: nil) {  [ index = index ] (url, error) in
                            if let url = url as? URL {
                                let item = CameraItem("\(millisecondsNow)_\(index)", mediaUrl: url, mediaType: type)
                                items.append(item)
                                dispatchGroup.leave()
                            } else {
                                dispatchGroup.leave()
                            }
                        }
                        break
                    }
                }
            }
            
            dispatchGroup.notify(queue: DispatchQueue.global()) {
                DispatchQueue.main.async {
                    self.parent.dismiss()
                    self.parent.parent?.handlePickedItems(items: items, pickedItemCount: results.count)
                }
            }
        }
    }
}
