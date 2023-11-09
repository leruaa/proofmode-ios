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

public extension ShapeStyle where Self == Color {
    static var debug: Color {
    #if DEBUG
        return Color(
            red: .random(in: 0...1),
            green: .random(in: 0...1),
            blue: .random(in: 0...1)
        )
    #else
        return Color(.clear)
    #endif
    }
}

enum NavigationScreen {
    case home
    case media
    case more
    case settings
    case howItWorks
    case dataLegend
    case digitalSignatures
    
    static func getBinding(navigationPath:Binding<[NavigationScreen]>, screen:NavigationScreen) -> Binding<Bool> {
        return Binding(get: {
            return navigationPath.wrappedValue.last == screen
        }, set: { val in
            if (navigationPath.wrappedValue.last == screen) {
                let _ = navigationPath.wrappedValue.popLast()
            }
        })
    }
}

public class MediaItemCollection: ObservableObject {
    init(mediaItems:[MediaItem]) {
        self.mediaItems = mediaItems
    }
    
    // MARK: -
    @Published var mediaItems: [MediaItem]
}

enum ShareItemInfo {
    case shareNothing
    /**
     url is set for re-share of original .zip file, otherwise nil
     */
    case shareMedia(assets: [CameraItem], url: URL? = nil)
    case shareC2PASignedMedia(assets: [CameraItem])
    case sharePublicKey(item: String)
}

enum ImportInfo {
    case nothing
    case importedAll(items: [CameraItem])
    case importedNone(items: [CameraItem], authStatus: PHAuthorizationStatus)
    case importedSome(items: [CameraItem], authStatus: PHAuthorizationStatus)
}

struct NavigationContainer<Content: View>: View {
    var content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(root: content)
        } else {
            // Fallback on earlier versions
            NavigationView(content: content).navigationViewStyle(.stack)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @EnvironmentObject var settings: Settings
    
    @Environment(\.isPreview) var isPreview
    
    @State private var navigationPath: [NavigationScreen] = [.home]
    
    @State var showCamera:Bool = false {
        didSet {
            if showCamera {
                // Reset when shown
                self.cameraItems.cameraItems = []
                clearSelectedAssets()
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
    
    @State var importInfo: ImportInfo = .nothing
    @State var importInfoPending: ImportInfo = .nothing
    @State var selectedAsset: CameraItem? = nil
    @State var selectedAssets: [CameraItem] = []
    @State private var dragOffset: CGFloat = 0
    
    @ObservedObject var cameraManager =  CameraManagerObserver(cameraManager: OrientationFixedCameraManager())
    
    var cameraItems = CameraItems(cameraItems: [])
    let cameraAvailable = UIImagePickerController.isSourceTypeAvailable(.camera)
    
    var body: some View {
        if !self.settings.onboarded {
            NavigationContainer {
                HowItWorksView(onboarding: true)
            }
        } else {
            NavigationContainer {
                ZStack(alignment: .topLeading) {
                    GeometryReader { geo in
                        HStack(alignment: .top, spacing: 0) {
                                activitiesView
                                    .frame(width: geo.size.width, height: geo.size.height)
                                if cameraAvailable {
                                    cameraView
                                        .frame(width: geo.size.width, height: geo.size.height)
                                }
                        }
                        .offset(x: dragOffset + (self.showCamera ? -geo.size.width : 0))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .if (cameraAvailable) { view in
                            view.modifier(DragGestureViewModifier(
                                onUpdate: { val in
                                    dragOffset = val.translation.width
                                    if showCamera {
                                        dragOffset = max(0, dragOffset)
                                    } else {
                                        dragOffset = min(0, dragOffset)
                                    }
                                },
                                onEnd: { maybeVal in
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
                        }
                        .preferredColorScheme(self.showCamera ? .dark : .light)
                        .environment(\.onAssetTapped, { asset in
                            if self.selectedAssets.count > 0 {
                                self.toggleAssetSelected(asset)
                            } else {
                                self.selectedAsset = asset
                                self.navigationPath.append(.media)
                            }
                        })
                        .environment(\.onAssetLongTapped, { asset in
                            self.toggleAssetSelected(asset)
                        })
                        .environment(\.selectedAssets, self.selectedAssets)
                        
                        navigationScreen(screen: .media, destination: self.singleAssetView, backButtonTitle: "")
                        navigationScreen(screen: .more, destination: MoreView(), backButtonTitle: "")
                        navigationScreen(screen: .settings, destination: SettingsView(), backButtonTitle: "More")
                        navigationScreen(screen: .howItWorks, destination: HowItWorksView(onboarding: false), backButtonTitle: "More")
                        navigationScreen(screen: .dataLegend, destination: DataLegendView(), backButtonTitle: "More")
                        navigationScreen(screen: .digitalSignatures, destination: DigitalSignaturesView(), backButtonTitle: "More")
                    }
                }
                .navigationBarHidden(true)
                .navigationBarTitle("")
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
            }
            .environment(\.onNavigateToScreen, { screen in
                navigationPath.append(screen)
            })
            .environment(\.onShareItem, onShareItem)
            .environment(\.onSharePublicKey, { publicKey in
                itemToShare = .sharePublicKey(item: publicKey)
            })
            .environment(\.onBundleItems, onBundleItems)
            .environment(\.onC2PAShareItems, onC2PAShareItems)
            .environment(\.onImportMedia, {
                clearSelectedAssets()
                self.showPhotoPicker = true
            })
            
            .sheet(isPresented: $showPhotoPicker, onDismiss: {
                importInfo = importInfoPending
                handleImportedItems()
            }) {
                PhotoPicker(parent: self, importInfo: self.$importInfoPending)
            }
            .sheet(isPresented: $showShareSheet, onDismiss: {
                itemToShare = .shareNothing
                clearSelectedAssets()
            }) {
                ShareSheetPopup(itemToShare: self.$itemToShare)
            }
            
            .modifier(ImportErrorModifier(importInfo: self.$importInfo))

            .onChange(of: showCamera) { show in
                if !show, self.cameraManager.processingItems.isEmpty {
                    saveCameraItems()
                }
            }
            .onChange(of: self.cameraManager.itemsBeingProcessed) { newValue in
                if newValue == 0, !self.showCamera {
                    saveCameraItems()
                }
            }
        }
    }
    
    private func navigationScreen(screen: NavigationScreen, destination: some View, backButtonTitle: String) -> some View {
        NavigationLink(destination: destination.customBackButton(title: backButtonTitle), isActive: NavigationScreen.getBinding(navigationPath: $navigationPath, screen: screen)) {
            EmptyView()
        }
    }
    
    private var activitiesView: some View {
        VStack {
            HStack(alignment: .center) {
                Spacer()
                Button(action: { navigationPath.append(.more) }) {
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
        .zIndex(0)
    }
    
    private var cameraView: some View {
        return ZStack {
            CameraView(cameraManager: self.cameraManager,
                       cameraItems: self.cameraItems,
                       showCamera: $showCamera,
                       onDone: { _ in
                withAnimation {
                    showCamera = false
                }
            }, onCancel: {
                withAnimation {
                    self.showCamera = false
                }
            })
            
            // This is just a small drag handle running along the left screen edge
            // so that screen swipes back to activity view will work smoothly.
            HStack {
                ZStack {
                }
                .frame(minWidth: 10, maxWidth: 10, minHeight: 0, maxHeight: .infinity)
                .background(.black.opacity(0.01))
                Spacer()
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
        }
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
    
    private func clearSelectedAssets() {
        self.selectedAssets.removeAll()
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
        self.itemToShare = .shareMedia(assets: assets, url: item as? URL)
    }
    
    private func onBundleItems(_ items: [CameraItem]) {
        self.itemToShare = .shareMedia(assets: items)
    }
    
    private func onC2PAShareItems(_ items: [CameraItem]) {
        self.itemToShare = .shareC2PASignedMedia(assets: items)
    }
    
    private var _singleAssetView: SingleAssetView = SingleAssetView(vm: SingleAssetViewViewModel())
    private var singleAssetView: some View {
        get {
            return _singleAssetView
                .onAppear {
                    let assets = Activities.shared.getAllCapturedAndImportedItems()
                    var index = 0
                    if let asset = self.selectedAsset {
                        index = assets.firstIndex(of: asset) ?? assets.firstIndex(where: { e in
                            return e.localAssetIdentifier == asset.localAssetIdentifier
                        }) ?? 0
                    }
                    _singleAssetView.update(assets: assets, index: index)
                }
        }
    }
    
    private func sharePublicKey() {
        if let publicKeyString = Proof.shared.getPublicKeyString() {
            self.itemToShare = .sharePublicKey(item: publicKeyString)
        }
    }
    
    func handleImportedItems() {
        switch self.importInfo {
        case .importedAll(items: let items):
            // Generate proof for them, if needed!
            let options = Settings.shared.toProofGenerationOptions()
            items.forEach { item in
                item.forceGenerateProof = false
                Proof.shared.process(mediaItem: item, options: options)
            }
            
            // Save to activity log
            let activity = Activity(type: .mediaImported(items: items), startTime: Date.now)
            Activities.shared.addActivity(activity: activity)
            break
        default:
            break
        }
    }
}

struct ImportErrorModifier: ViewModifier {
    @Binding var importInfo: ImportInfo
    
    func body(content: Content) -> some View {
        let showAlert = Binding(
            get: { return true },
            set: { if !$0 {
                self.importInfo = .nothing
            } }
        )
        switch importInfo {
        case .nothing, .importedAll(items: _):
            return AnyView(content)
        case .importedNone( _, let authStatus), .importedSome(_, let authStatus):
            let onlySomeFailed: Bool = {
                if case .importedSome(_,_) = importInfo {
                    return true
                } else {
                    return false
                }
            }()
            let settingsOption = [PHAuthorizationStatus.denied, PHAuthorizationStatus.limited].contains(authStatus)
            let pickOption = [PHAuthorizationStatus.limited].contains(authStatus)
            return AnyView(content
                .alert(
                    "Error",
                    isPresented: showAlert
                ) {
                    if settingsOption, let url = URL(string: UIApplication.openSettingsURLString),
                       UIApplication.shared.canOpenURL(url) {
                        Button("Open settings", role: .none) {
                            UIApplication.shared.open(url, options: [:], completionHandler: nil)
                        }
                    }
                    if pickOption, let vc = UIWindow.getTopViewController() {
                        Button("Select photos available to app", role: .none) {
                            showAlert.wrappedValue.toggle()
                            PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: vc)
                        }
                    }
                    Button("Cancel", role: .cancel) {
                    }
                } message: {
                    Text("Failed to load " + (onlySomeFailed ? "some" : "any") + " of the selected items!" + (
                        pickOption ? " You need to give the app access to the selected photos." :
                            settingsOption ? " You need to give the app access to the photos library." : ""))
                }
            )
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

    @Binding var importInfo: ImportInfo
    
    func makeCoordinator() -> PhotoPicker.Coordinator {
        return Coordinator(parent: self)
    }
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<PhotoPicker>) -> PHPickerViewController {
        self.importInfo = .nothing
        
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

            var index = 0
            var items: [CameraItem] = []

            for pickedItem in results {
                index += 1
                if let localAssetIdentifier = pickedItem.assetIdentifier {
                    dispatchGroup.enter()
                    let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localAssetIdentifier], options: nil)
                    if fetchResult.count > 0 {
                        DispatchQueue.main.async {
                            let item = CameraItem(asset: fetchResult.object(at: 0))
                            items.append(item)
                            item.calculateHash { _, _ in
                                dispatchGroup.leave()
                            }
                        }
                        continue
                    } else {
                        dispatchGroup.leave()
                    }
                }
                
                // Try to fetch via URL instead
//                let itemProvider = pickedItem.itemProvider
//                for type in [UTType.data, UTType.image, UTType.video, UTType.livePhoto, UTType.movie] {
//                    if itemProvider.hasItemConformingToTypeIdentifier(type.identifier) {
//                        dispatchGroup.enter()
//                        itemProvider.loadItem(forTypeIdentifier: type.identifier, options: nil) {  [ index = index ] (url, error) in
//                            if let url = url as? URL {
//                                let item = CameraItem("\(millisecondsNow)_\(index)", mediaUrl: url, mediaType: type)
//                                items.append(item)
//                                dispatchGroup.leave()
//                            } else {
//                                dispatchGroup.leave()
//                            }
//                        }
//                        break
//                    }
//                }
            }
            
            dispatchGroup.notify(queue: DispatchQueue.global()) {
                DispatchQueue.main.async {
                    var importInfo: ImportInfo = .nothing
                    if results.count > 0 {
                        let authStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
                        if items.count == results.count {
                            importInfo = .importedAll(items: items)
                        } else if items.count == 0 {
                            importInfo = .importedNone(items: items, authStatus: authStatus)
                        } else {
                            importInfo = .importedSome(items: items, authStatus: authStatus)
                        }
                    }

                    self.parent.importInfo = importInfo
                    self.parent.dismiss()
                }
            }
        }
    }
}
