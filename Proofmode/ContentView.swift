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
        willSet(value) {
            if value {
                let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
                if authStatus == .notDetermined {
                    self.showCamera = false
                    AVCaptureDevice.requestAccess(for: .video) { granted in
                        if granted {
                            self.showCamera = true
                        }
                    }
                }
            }
        }
    }
    @State var showPhotoPicker: Bool = false    
    @State var itemsToShare:[Any]? = nil {
        didSet {
            if itemsToShare?.count ?? 0 > 0 {
                showShareSheet = true
            }
        }
    }
    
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
                            MainView()
                                .disabled(self.showDrawer ? true : false)
                                .zIndex(0)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        NavigationLink(destination: DigitalSignaturesView(), tag: "DigitalSignatures", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: SettingsView(), tag: "Settings", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: NoProofView().environmentObject(self.mediaItems), tag: "NoProofView", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: ShareProofView().environmentObject(self.mediaItems), tag: "ShareProofView", selection: self.$currentScreenObject.currentScreen) {
                            EmptyView()
                        }
                        NavigationLink(destination: CameraItemPicker(onDone: { selectedItems in
                            print("Selected items", selectedItems)
                            for item in selectedItems {
                                if let image = item.image {
                                    let rawData = image.cgImage?.dataProvider?.data as Data?
                                    if let rawData = rawData {
                                        print("Yeag!")
                                    }
                                }
                            }
                        }).environmentObject(self.mediaItems), tag: "CameraItemPicker", selection: self.$currentScreenObject.currentScreen) {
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
                                        .foregroundColor(settings.isOn ? Color.black : Color.white)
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
                                    .foregroundColor(settings.isOn ? Color.black : Color.white)
                            }
                        }
                    })
                    .ignoresSafeArea()
                    
                    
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
                    CameraPicker(parent: self)
                }
                .sheet(isPresented: self.$showShareSheet, onDismiss: {
                    showShareSheet = false
                }) {
                    ShareSheet(sharedItems: self.$itemsToShare) { success in
                        print("Done")
                    }
                }
            }
        }.environmentObject(currentScreenObject)
            .onReceive(currentScreenObject.$currentScreen) { val in
                print("Screen changing to \(val ?? "")")
            }
            .environmentObject(cameraItems)
    }
    
    private func sharePublicKey() {
        if let publicKeyString = Proof.shared.getPublicKeyString() {
            self.itemsToShare = [ publicKeyString ]
        }
    }
    
    private func printInfo() {
        print("Screen: \(self.currentScreenObject.currentScreen ?? "")")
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
        let cameraItems = CameraItems(cameraItems: [CameraItem(id: "1", image: nil, url: nil)])
        return ContentView().environmentObject(settings).environmentObject(currentScreenObject).environmentObject(MediaItemCollection(mediaItems:[]))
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
                                let item = MediaItem(mediaUrl: url, mediaType: (type == UTType.video ? PHAssetResourceType.video : PHAssetResourceType.photo))
                                items.append(item)
                                dispatchGroup.leave()
                            } else {
                                dispatchGroup.leave()
                            }
                        }
                        dispatchGroup.enter()
                        itemProvider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, error in
                            if let data = data {
                                print("Got data", data)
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
                    for item in items {
                        item.forceGenerateProof = false
                        let _ = Proof.shared.processingQueue.process(mediaItem: item)
                    }
                    self.parent.parent?.mediaItems.mediaItems = items
                    
                    picker.dismiss(animated: true, completion: nil)
                    
                    if !items.allSatisfy({ mediaItem in
                        return mediaItem.hasProof
                    }){
                        self.parent.currentScreen.currentScreen = "NoProofView"
                    } else {
                        self.parent.currentScreen.currentScreen = "ShareProofView"
                    }
                }
            }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var parent: ContentView?
    @EnvironmentObject var currentScreen: CurrentScreen
    @EnvironmentObject<CameraItems> var cameraItems: CameraItems
    
    func makeCoordinator() -> CameraPicker.Coordinator {
        return Coordinator(parent: self)
    }
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<CameraPicker>) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.showsCameraControls = false
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        picker.mediaTypes = UIImagePickerController.availableMediaTypes(for: .camera) ?? [UTType.image.identifier, UTType.video.identifier]
        picker.isToolbarHidden = true
        picker.isNavigationBarHidden = true
        //        let overlayView = CameraOverlayView.createInstance(cameraController: picker, onDone: onDoneButton, onCancel: onCancelButton)
        //        picker.cameraOverlayView = overlayView
        //        overlayView.updateItemCount(items: self.cameraItems.cameraItems.count)
        //
        let overlay = UIHostingController(rootView: CameraOverlayView(picker: picker, onDone: onDoneButton, onCancel: onCancelButton).environmentObject(self.cameraItems))
        overlay.loadView()
        overlay.view.backgroundColor = .clear
        overlay.view.frame = picker.view.bounds
        picker.cameraOverlayView = overlay.view
        return picker
    }
    
    private func onDoneButton() {
        self.parent?.showCamera = false
        if self.cameraItems.cameraItems.count > 0 {
            self.parent?.currentScreenObject.currentScreen = "CameraItemPicker"
        }
    }
    
    private func onCancelButton() {
        self.parent?.showCamera = false
    }
    
    func addItem(item: CameraItem) {
        DispatchQueue.main.async {
            self.cameraItems.cameraItems.append(item)
            self.cameraItems.objectWillChange.send()
        }
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent:CameraPicker
        
        init(parent:CameraPicker) {
            self.parent = parent
            let status = PHPhotoLibrary.authorizationStatus()
            if status == .notDetermined {
                PHPhotoLibrary.requestAuthorization({status in
                })
            }
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            //picker.dismiss(animated: true, completion: nil)
            
            let type = info[UIImagePickerController.InfoKey.mediaType] as? String ?? UTType.image.identifier
            if type == UTType.video.identifier || type == UTType.movie.identifier, let mediaUrl = info[UIImagePickerController.InfoKey.mediaURL] as? URL {
                self.storeVideo(video: mediaUrl) { assetIdentifier in
                    if let assetIdentifier = assetIdentifier {
                        let cameraItem = CameraItem(id: assetIdentifier, image: nil, url: mediaUrl)
                        self.parent.addItem(item: cameraItem)
                    }
                }
            }
            else if let originalImage = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                self.storeImage(image: originalImage) { (assetIdentifier) in
                    //asset
                    if let assetIdentifier = assetIdentifier {
                        let cameraItem = CameraItem(id: assetIdentifier, image: originalImage, url: nil)
                        self.parent.addItem(item: cameraItem)
                    }
                }
            }
            
        }
        
        func storeImage(image:UIImage,completion:@escaping (String?) -> Void){
            var createdObject: PHObjectPlaceholder?
            
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetChangeRequest.creationRequestForAsset(from: image)
                createdObject = request.placeholderForCreatedAsset
            }) { saved, error in
                completion(saved ? createdObject?.localIdentifier : nil)
            }
        }
        
        func storeVideo(video:URL,completion:@escaping (String?) -> Void){
            var createdObject: PHObjectPlaceholder?
            
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: video)
                createdObject = request?.placeholderForCreatedAsset
            }) { saved, error in
                completion(saved ? createdObject?.localIdentifier : nil)
            }
        }
    }
}

class CameraMode: ObservableObject {
    @Published var mode: UIImagePickerController.CameraCaptureMode = .photo
    var observer: NSKeyValueObservation? = nil
    
    deinit {
        observer?.invalidate()
    }
    
    init(picker: UIImagePickerController?) {
        if let picker = picker {
            self.mode = picker.cameraCaptureMode
            self.observer = picker.observe(\.cameraCaptureMode, options: [.new, .initial]) { (picker, change) in
                self.setCameraMode(mode: picker.cameraCaptureMode)
            }
        }
    }
    
    func setCameraMode(mode: UIImagePickerController.CameraCaptureMode) {
        self.mode = mode
        self.objectWillChange.send()
    }
}

class CameraItem: ObservableObject, Identifiable {
    let id: String
    var selected: Bool = true {
        didSet {
            self.objectWillChange.send()
        }
    }
    var image: UIImage? {
        didSet {
            self.objectWillChange.send()
        }
    }
    let url: URL?
    
    init(id: String, image: UIImage?, url: URL?) {
        self.id = id
        self.image = image
        self.url = url
    }
}

class CameraItems: ObservableObject {
    @Published var cameraItems: [CameraItem]
    private var cancellables = [AnyObject]()

    init(cameraItems:[CameraItem]) {
        self.cameraItems = cameraItems
    }
}

class ObservedCameraItems: ObservableObject {
    var cameraItems: [CameraItem]
    private var cancellables = [AnyObject]()

    init() {
        cameraItems = []
    }

    func setItems(cameraItems:[CameraItem]) {
        self.cameraItems = cameraItems
            self.cameraItems.forEach({
                let c = $0.objectWillChange.sink(receiveValue: {
                    print("Child changed!")
                    self.objectWillChange.send()
                })

                // Important: You have to keep the returned value allocated,
                // otherwise the sink subscription gets cancelled
                self.cancellables.append(c)
            })
        self.objectWillChange.send()
    }
}

struct CameraOverlayView: View {
    @Environment(\.isPreview) var isPreview
    @EnvironmentObject<CameraItems> var cameraItems: CameraItems
    
    @State var isRecording: Bool = false
    @StateObject var cameraCaptureMode: CameraMode
    
    var picker: UIImagePickerController?
    var onDone: (() -> Void)?
    var onCancel: (() -> Void)?
    
    init(picker: UIImagePickerController?, onDone: (() -> Void)? = nil, onCancel: (() -> Void)? = nil) {
        self.picker = picker
        self.onDone = onDone
        self.onCancel = onCancel
        self._cameraCaptureMode = StateObject(wrappedValue: CameraMode(picker: picker))
    }
    
    var body: some View {
        GeometryReader { geoTop in
            ZStack(alignment: .top) {
                Color(.clear)
                HStack(alignment: .center) {
                    Button(action: {
                        onCancel?()
                    }) {
                        Text("Cancel")
                    }.padding(20)
                    Spacer()
                    Text("Items: \(cameraItems.cameraItems.count)").foregroundColor(.white)
                    Spacer()
                    Button(action: {
                        onDone?()
                    }) {
                        Text("Done")
                    }.padding(20)
                        .disabled(cameraItems.cameraItems.count == 0)
                }.background(Color.black.opacity(0.2)).tint(Color.white)
                
                ZStack(alignment: .bottom) {
                    Color.clear
                    HStack(alignment: .center) {
                        if self.cameraCaptureMode.mode == .photo {
                            Button(action: {
                                self.picker?.cameraCaptureMode = .video
                            }) {
                                Image("ic_cam_video")
                                    .resizable()
                                    .frame(width: 30, height: 30)
                                    .tint(.white)
                            }.padding(20)
                            
                        } else {
                            Button(action: {
                                self.picker?.cameraCaptureMode = .photo
                            }) {
                                Image("ic_cam_photo")
                                    .resizable()
                                    .frame(width: 30, height: 30)
                                    .tint(.white)
                            }.padding(20).disabled(self.isRecording)
                        }
                        Spacer()
                        if self.cameraCaptureMode.mode == .video {
                            if self.isRecording {
                                Button(action: {
                                    self.picker?.stopVideoCapture()
                                    isRecording = false
                                }) {
                                    ZStack(alignment: .center) {
                                        RoundedRectangle(cornerRadius: 30)
                                            .stroke(Color.white, lineWidth: 2)
                                            .frame(width: 60, height: 60)
                                        RoundedRectangle(cornerRadius: 4)
                                            .stroke(Color.clear, lineWidth: 0)
                                            .background(.red).cornerRadius(4)
                                            .frame(width: 28, height: 28)
                                    }
                                }
                                
                            } else {
                                Button(action: {
                                    if let picker = self.picker {
                                        isRecording = picker.startVideoCapture()
                                    }
                                }) {
                                    ZStack(alignment: .center) {
                                        RoundedRectangle(cornerRadius: 30)
                                            .stroke(Color.white, lineWidth: 2)
                                            .frame(width: 60, height: 60)
                                        RoundedRectangle(cornerRadius: 24)
                                            .stroke(Color.clear, lineWidth: 0)
                                            .background(.red).cornerRadius(24)
                                            .frame(width: 48, height: 48)
                                    }
                                }.frame(maxWidth: .infinity)
                            }
                        } else {
                            Button(action: {
                                self.picker?.takePicture()
                            }) {
                                ZStack(alignment: .center) {
                                    RoundedRectangle(cornerRadius: 30)
                                        .stroke(Color.white, lineWidth: 2)
                                        .frame(width: 60, height: 60)
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.clear, lineWidth: 0)
                                        .background(.white).cornerRadius(20)
                                        .frame(width: 40, height: 40)
                                }
                            }.frame(maxWidth: .infinity)
                        }
                        Spacer()
                        Button(action: {
                            if let picker = self.picker {
                                picker.cameraDevice = picker.cameraDevice == .front ? .rear : .front
                            }
                        }) {
                            Image("ic_switch")
                                .resizable()
                                .frame(width: 30, height: 30)
                                .tint(.white)
                        }.padding(20).disabled(self.isRecording)
                    }
                    .frame(width: nil, height: 100)
                    .background(Color.black.opacity(0.2))
                    .edgesIgnoringSafeArea([])
                    
                    
                }
                .edgesIgnoringSafeArea([])
            }.frame(width: self.picker?.view.bounds.width ?? 0, height: self.picker?.view.bounds.height ?? 0)
        }
    }
}
