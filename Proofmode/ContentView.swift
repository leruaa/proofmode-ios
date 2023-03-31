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

extension Binding {
    
    /// When the `Binding`'s `wrappedValue` changes, the given closure is executed.
    /// - Parameter closure: Chunk of code to execute whenever the value changes.
    /// - Returns: New `Binding`.
    func onUpdate(_ closure: @escaping () -> Void) -> Binding<Value> {
        Binding(get: {
            wrappedValue
        }, set: { newValue in
            wrappedValue = newValue
            closure()
        })
    }
}

struct ContentView: View {
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @EnvironmentObject var settings: Settings
    
    @Environment(\.isPreview) var isPreview
    
    @StateObject var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "Home")
    @State var showDrawer = false
    @State var cameraItems:CameraItems = CameraItems(cameraItems: [])
    
    /**
     Whether or not to show share sheet. Do not set this directly, instead use "itemsToShare" below. When set to something, the share sheet will be displayed. To remove, set itemsToShare to nil.
     */
    @State var showShareSheet:Bool = false
    @State var showCamera:Bool = false {
        didSet {
            if showCamera {
                // Reset when shown
                self.cameraItems.cameraItems = []
            }
        }
    }
    @State var showPhotoPicker: Bool = false
    @State var itemToShare:Any? = nil {
        didSet {
            if itemToShare != nil {
                showShareSheet = true
            }
        }
    }

    // TODO remove!
    @State var itemsToShare:[Any]? = nil {
        didSet {
            if itemsToShare?.count ?? 0 > 0 {
                showShareSheet = true
            }
        }
    }
    @State var showSomeFailedAlert: Bool = false
    @State var showAllFailedAlert: Bool = false
    @State var selectedAsset: CameraItem? = nil
    @State var selectedAssets: [CameraItem] = []
    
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
                            ActivitiesView(onCameraButton: {
                                self.showCamera = true
                            })
                                .disabled(self.showDrawer ? true : false)
                                .zIndex(0)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        NavigationLink(destination: ActivitiesView(onCameraButton: {
                            print("Show camera")
                            self.showCamera = true
                        }), tag: "Activities", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: DigitalSignaturesView(), tag: "DigitalSignatures", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: SettingsView(), tag: "Settings", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
//                        NavigationLink(destination: GenerateProofView().environmentObject(self.mediaItems).environmentObject(self.cameraItems), tag: "GenerateProofView", selection: self.$currentScreenObject.currentScreen) {
//                            EmptyView()
//                        }
                        NavigationLink(destination: ShareProofView().environmentObject(self.mediaItems), tag: "ShareProofView", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: CameraItemPicker(onDone: { selectedItems in
                            self.cameraItems.cameraItems = selectedItems
                            self.currentScreenObject.currentScreen = "GenerateProofView" // Let view save camera items
                        }, onCancel: {
                            self.currentScreenObject.currentScreen = "Home"
                        }
                                                                    ).environmentObject(self.mediaItems), tag: "CameraItemPicker", selection: self.$currentScreenObject.currentScreen) {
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
                                
                                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                    Button(action: {
                                        self.showDrawer = false
                                        DispatchQueue.main.async {
                                            withAnimation {
                                                self.showCamera = true
                                            }
                                        }
                                    }) {
                                        Text("Open camera")
                                    }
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
                    cameraItems.cameraItems = []
                }) {
                    PhotoPicker(parent: self)
                }
                .fullScreenCover(isPresented: self.$showCamera, onDismiss: {
                    showCamera = false
                }) {
                    CameraView(onDone: { cameraItems in
                        showCamera = false
                        if cameraItems.count > 0 {
                            // Save to activity log
                            let activity = Activity(type: .mediaCaptured(items: cameraItems), startTime: Date.now)
                            Activities.shared.addActivity(activity: activity)
                        }
                    }, onCancel: {
                        showCamera = false
                    })
                }
//                .sheet(isPresented: self.$showShareSheet, onDismiss: {
//                    showShareSheet = false
//                }) {
//                    ShareSheet(sharedItems: self.itemsToShare) { success in
//                        print("Done")
//                    }
//                }
                
                .sheet(isPresented: $showShareSheet, onDismiss: {
                    showShareSheet = false
                    selectedAssets = []
                }) {
                    ShareSheetPopup(selectedAssets: self.selectedAssets, itemToShare: self.itemToShare)
                }
                
                // Failed to pick ALL items alert
                .alert(
                    "Error",
                    isPresented: self.$showAllFailedAlert
                ) {
                    Button("Cancel") {
                        self.mediaItems.mediaItems = []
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
                        self.mediaItems.mediaItems = []
                    }
                    Button("Continue") {
                        self.processMediaItems()
                    }
                } message: {
                    Text("Only \(self.mediaItems.mediaItems.count) of the picked items could be loaded")
                }
            }
        }.environmentObject(currentScreenObject)
            .onReceive(currentScreenObject.$currentScreen) { val in
                print("Screen changing to \(val ?? "")")
            }
            .environmentObject(cameraItems)
            .environment(\.onShareItem, onShareItem)
            .environment(\.onBundleItems, onBundleItems)
        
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
        self.selectedAssets = assets
        self.itemToShare = item
    }

    private func onBundleItems(_ items: [CameraItem]) {
        self.selectedAssets = items
        self.showShareSheet = true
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
            self.itemsToShare = [ publicKeyString ]
        }
    }
    
    private func printInfo() {
        print("Screen: \(self.currentScreenObject.currentScreen ?? "")")
    }
    
    func processMediaItems() {
        self.currentScreenObject.currentScreen = "GenerateProofView"
    }
    
    func showAllItemsFailedAlert() {
        self.showAllFailedAlert = true
    }

    func showSomeItemsFailedAlert() {
        self.showSomeFailedAlert = true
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
            
            var items: [MediaItem] = []
            for pickedItem in results {
                
                if let localAssetIdentifier = pickedItem.assetIdentifier {
                    dispatchGroup.enter()
                    let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localAssetIdentifier], options: nil)
                    if fetchResult.count > 0 {
                        DispatchQueue.main.async {
                            let item = MediaItem(asset: fetchResult.object(at: 0))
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
                                let item = MediaItem(mediaUrl: url, mediaType: type)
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
                    self.parent.parent?.mediaItems.mediaItems = items
                    picker.dismiss(animated: true, completion: nil)
                    if items.count != results.count {
                        if items.count == 0 {
                            self.parent.parent?.showAllItemsFailedAlert()
                        } else {
                            self.parent.parent?.showSomeItemsFailedAlert()
                        }
                    } else {
                        self.parent.parent?.processMediaItems()
                    }
                }
            }
        }
    }
}
