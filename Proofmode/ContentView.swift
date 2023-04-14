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


class CurrentScreen: ObservableObject {
    @Published var currentScreen:String?
    init(defaultValue:String) {
        self.currentScreen = defaultValue
    }
    func setScreen(screen:String) {
        withAnimation {
            self.currentScreen = screen
            self.objectWillChange.send()
        }
    }
}


enum ShareItemInfo {
    case shareNothing
    case shareMedia(assets: [CameraItem])
    case shareImportedMedia(assets: [CameraItem])
    case sharePublicKey(item: String)
}

struct ContentView: View {
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @EnvironmentObject var settings: Settings
    
    @Environment(\.isPreview) var isPreview
    
    @StateObject var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "Home")
    @State var showDrawer = false
    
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
    
    var cameraManager =  CameraManagerObserver(cameraManager: CameraManager())
    var cameraItems = CameraItems(cameraItems: [])
    
    var body: some View {
        let drag = DragGesture()
            .onEnded {
                if $0.translation.width < -100 {
                    withAnimation {
                        self.showDrawer = false
                    }
                }
            }
        let closeDrawerTap = TapGesture()
            .onEnded {
                withAnimation {
                    self.showDrawer = false
                }
            }
        if isPreview {
            showDrawer = true
        }
        return GeometryReader { geoTop in
            if !self.settings.onboarded {
                NavigationView {
                    GeometryReader { geometry in
                        HowItWorksView(onboarding: true)
                    }
                }
                .navigationViewStyle(.stack)
            } else {
                NavigationView {
                    ZStack(alignment: .topLeading) {
                        
                        ZStack(alignment: .topLeading) {
                            GeometryReader { geo in
                                HStack(alignment: .top, spacing: 0) {
                                    ZStack {
                                        CameraView(cameraManager: self.cameraManager,
                                                   cameraItems: self.cameraItems,
                                                   onDone: { _ in
                                            self.saveCameraItems()
                                            withAnimation {
                                                showCamera = false
                                            }
                                        }, onCancel: {
                                            withAnimation {
                                                self.showCamera = false
                                            }
                                        })
                                        .frame(width: geo.size.width, height: geo.size.height)

                                        // This is just a small drag handle running along the right screen edge
                                        // so that screen swipes back to activity view will work smoothly.
                                        HStack {
                                            Spacer()
                                            ZStack {
                                            }
                                                .frame(width: 10, height: geo.size.height)
                                                .background(.black.opacity(0.01))
                                        }
                                        .frame(width: geo.size.width, height: geo.size.height)
                                    }
                                    .frame(width: geo.size.width, height: geo.size.height)
                                    .zIndex(1)
                                    
                                    ActivitiesView(onCameraButton: {
                                        withAnimation {
                                            self.showCamera = true
                                        }
                                    })
                                    .background(.white)
                                    .frame(width: geo.size.width, height: geo.size.height)
                                    .zIndex(0)
                                    
                                }.offset(x: dragOffset + (self.showCamera ? 0 : -geo.size.width))
                                    .disabled(self.showDrawer ? true : false)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .preferredColorScheme(self.showCamera ? .dark : .light)
                                    .modifier(DragGestureViewModifier(
                                        onUpdate: { val in
                                            dragOffset = val.translation.width
                                            if showCamera {
                                                dragOffset = min(0, dragOffset)
                                            } else {
                                                dragOffset = max(0, dragOffset)
                                            }
                                        },
                                        onEnd: {
                                            if dragOffset > 50 && !showCamera {
                                                withAnimation {
                                                    dragOffset = 0
                                                    showCamera = true
                                                }
                                            } else if dragOffset < -50 && showCamera {
                                                self.saveCameraItems()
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
                                            self.currentScreenObject.setScreen(screen: "SingleAssetView")
                                        }
                                    })
                                    .environment(\.onAssetLongTapped, { asset in
                                        self.toggleAssetSelected(asset)
                                    })
                                    .environment(\.selectedAssets, self.selectedAssets)
                            }
                        }
                        
                        if self.showDrawer {
                            Text("")
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Color.black.opacity(0.4))
                                .gesture(closeDrawerTap)
                                .zIndex(2)
                            ZStack() {
                                DrawerView(showDrawer: self.$showDrawer)
                                    .accentColor(Color("colorAccent"))
                            }
                            .frame(width: geoTop.size.width/2)
                            .transition(.move(edge: .leading))
                            .padding(.top, geoTop.safeAreaInsets.top)
                            .zIndex(3)
                            .gesture(drag)
                        }
                        
                        // Links from drawer menu (invisible, just for navigation)
                        NavigationLink(destination: HowItWorksView(onboarding: false), tag: "HowItWorks", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: DataLegendView(), tag: "DataLegend", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: self.singleAssetView, tag: "SingleAssetView", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: DigitalSignaturesView(), tag: "DigitalSignatures", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: SettingsView(), tag: "Settings", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: ShareProofView().environmentObject(self.mediaItems), tag: "ShareProofView", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                    }
                    .navigationTitle("")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar(content: {
                        ToolbarItem(placement: ToolbarItemPlacement.navigationBarLeading) {
                            if !self.showDrawer {
                                Button(action: {
                                    withAnimation {
                                        self.showDrawer.toggle()
                                    }
                                }) {
                                    Image(systemName: "line.horizontal.3")
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(Color.black)
                                }
                            }
                        }
                        ToolbarItem(placement: ToolbarItemPlacement.navigationBarTrailing) {
                            Menu {
                                Button(action: {
                                    self.showDrawer = false
                                    DispatchQueue.main.async {
                                        withAnimation {
                                            self.showPhotoPicker = true
                                        }
                                    }
                                }) {
                                    Text("Select media")
                                }
                                
                                Button(action: {
                                    withAnimation {
                                        self.showDrawer = false
                                        self.sharePublicKey()
                                    }
                                }) {
                                    Text("Share Public Key...")
                                }
                                
                            } label: {
                                Image(systemName: "chevron.down.circle")
                                    .frame(width: 24, height: 24)
                                    .foregroundColor(Color.black)
                            }
                        }
                    })
                    //.ignoresSafeArea()
                    
                    
                }
                .navigationViewStyle(.stack)
                .sheet(isPresented: self.$showPhotoPicker, onDismiss: {
                    showPhotoPicker = false
                    selectedAssets = []
                }) {
                    PhotoPicker(parent: self)
                }
                //                .fullScreenCover(isPresented: self.$showCamera, onDismiss: {
                //                    showCamera = false
                //                }) {
                //                    CameraView(onDone: { cameraItems in
                //                        showCamera = false
                //                        if cameraItems.count > 0 {
                //                            // Save to activity log
                //                            let activity = Activity(type: .mediaCaptured(items: cameraItems), startTime: Date.now)
                //                            Activities.shared.addActivity(activity: activity)
                //                        }
                //                    }, onCancel: {
                //                        showCamera = false
                //                    })
                //                }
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
                    Button("Cancel") {
                        self.selectedAssets = []
                    }
                    Button("Continue") {
                        self.itemToShare = .shareImportedMedia(assets: self.selectedAssets)
                    }
                } message: {
                    Text("Only \(self.mediaItems.mediaItems.count) of the picked items could be loaded")
                }
            }
        }.environmentObject(currentScreenObject)
            .onReceive(currentScreenObject.$currentScreen) { val in
                print("Screen changing to \(val ?? "")")
            }
            .environment(\.onShareItem, onShareItem)
            .environment(\.onSharePublicKey, { publicKey in
                itemToShare = .sharePublicKey(item: publicKey)
            })
            .environment(\.onBundleItems, onBundleItems)
        
    }
    
    private func saveCameraItems() {
        if cameraItems.cameraItems.count > 0 {
            // Save to activity log
            let activity = Activity(type: .mediaCaptured(items: cameraItems.cameraItems), startTime: Date.now)
            Activities.shared.addActivity(activity: activity)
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
            let assets = Activities.shared.getAllCapturedItems()
            var index = 0
            if let asset = self.selectedAsset {
                index = assets.firstIndex(of: asset) ?? 0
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
        self.selectedAssets = items
        if items.count != pickedItemCount {
            if items.count == 0 {
                self.showAllItemsFailedAlert()
            } else {
                self.showSomeItemsFailedAlert()
            }
        } else {
            self.itemToShare = .shareImportedMedia(assets: items)
        }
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
    @State static var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "Settings")
    static var previews: some View {
        let settings = Settings.shared
        settings.onboarded = true
        settings.isOn = true
        let cameraItems = CameraItems(cameraItems: [])
        return ContentView().environmentObject(settings).environmentObject(currentScreenObject).environmentObject(MediaItemCollection(mediaItems:[]))
            .environmentObject(cameraItems)
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    var parent: ContentView?
    @EnvironmentObject var currentScreen: CurrentScreen
    @EnvironmentObject<CameraItems> var cameraItems: CameraItems
    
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
            
            var items: [CameraItem] = []
            for pickedItem in results {
                if let localAssetIdentifier = pickedItem.assetIdentifier {
                    dispatchGroup.enter()
                    let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localAssetIdentifier], options: nil)
                    if fetchResult.count > 0 {
                        DispatchQueue.main.async {
                            let item = CameraItem(asset: fetchResult.object(at: 0))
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
                        itemProvider.loadItem(forTypeIdentifier: type.identifier, options: nil) { (url, error) in
                            if let url = url as? URL {
                                let item = CameraItem(mediaUrl: url, mediaType: type)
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
                    picker.dismiss(animated: true, completion: nil)
                    self.parent.parent?.handlePickedItems(items: items, pickedItemCount: results.count)
                }
            }
        }
    }
}
