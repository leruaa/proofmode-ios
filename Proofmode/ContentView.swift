//
//  ContentView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI
import MobileCoreServices
import Photos

class CurrentScreen: ObservableObject {
    @Published var currentScreen:String?
    init(defaultValue:String) {
        self.currentScreen = defaultValue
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
    @EnvironmentObject<PhotoCollection> var photos: PhotoCollection
    @EnvironmentObject var settings: Settings
    @Environment(\.isPreview) var isPreview
    
    @State var showDrawer = false
    @State var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "Home")
    @State var showMenu = false
    @State var menuTop:CGFloat = 0
    @State var menuRight:CGFloat = 0
    
    /**
     Whether or not to show share sheet. Do not set this directly, instead use "itemsToShare" below. When set to something, the share sheet will be displayed. To remove, set itemsToShare to nil.
     */
    @State var showSheet = false
    @State var showShareSheet = false
    @State var itemsToShare:[Any]? = nil {
        didSet {
            showShareSheet = itemsToShare?.count ?? 0 > 0
            showSheet = showShareSheet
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
        
        let closeMenuTap = TapGesture()
            .onEnded {
                withAnimation {
                    self.showMenu = false
                }
            }
        if isPreview {
            showDrawer = true
        }
        return GeometryReader { geoTop in
            ZStack {
                if !self.settings.onboarded {
                    NavigationView {
                        GeometryReader { geometry in
                            HowItWorksView(onboarding: true)
                        }
                    }
                } else {
                    let _ = Self._printChanges()
                    let _ = print(self.currentScreenObject.currentScreen)
                    NavigationView {
                        GeometryReader { geometry in
                            
                            ZStack(alignment: .leading) {
                                MainView()
                                    .disabled(self.showDrawer ? true : false)
                                    .zIndex(0)
                                if self.showDrawer {
                                    Text("")
                                        .frame(width: geometry.size.width, height: geometry.size.height)
                                        .background(Color.black.opacity(0.4))
                                        .gesture(closeDrawerTap)
                                        .zIndex(2)
                                    ZStack() {
                                        DrawerView(showDrawer: self.$showDrawer)
                                            .accentColor(Color("colorAccent"))
                                    }
                                    .frame(width: geometry.size.width/2)
                                    .transition(.move(edge: .leading))
                                    .padding(.top, geoTop.safeAreaInsets.top)
                                    .zIndex(3)
                                }
                                
                                // Menu background. Tap on it to close the menu.
                                if self.showMenu {
                                    ZStack(alignment: .topTrailing) {
                                        Color(.red).opacity(0.2).gesture(closeMenuTap)
                                        ZStack(alignment: .topTrailing) {
                                        VStack(alignment: .leading, spacing: 0) {
                                            Button(action: {
                                                //withAnimation {
                                                self.showMenu = false
                                                self.showDrawer = false
                                                //}
                                                DispatchQueue.main.async {
                                                    withAnimation {
                                                        self.showSheet = true
                                                    }
                                                }
                                            }) {
                                                Text("Open Photo")
                                            }
                                            .foregroundColor(.black).padding()
                                            
                                            Button(action: {
                                                withAnimation {
                                                    self.showMenu = false
                                                    self.showDrawer = false
                                                    self.sharePublicKey()
                                                }
                                            }) {
                                                Text("Share Public Key...")
                                            }
                                            .foregroundColor(.black).padding()
                                        }
                                        }
                                        .background(Color.white)
                                        .offset(x: -(geometry.frame(in: .global).width - self.menuRight), y: self.menuTop + geometry.safeAreaInsets.top)
                                        
                                    }
                                    .frame(
                                        width: geometry.frame(in: .global).width,
                                        height: geometry.frame(in: .global).height
                                    )
                                    .zIndex(10)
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
                                NavigationLink(destination: NoProofView().environmentObject(self.photos), tag: "NoProofView", selection: self.$currentScreenObject.currentScreen) {
                                    EmptyView()
                                }
                                NavigationLink(destination: ShareProofView().environmentObject(self.photos), tag: "ShareProofView", selection: self.$currentScreenObject.currentScreen) {
                                    EmptyView()
                                }
                            }
                            .edgesIgnoringSafeArea(.all)
                            .gesture(drag)
                        }
                        .edgesIgnoringSafeArea(.all)
                        .navigationBarTitle("", displayMode: .inline)
                        .navigationBarItems(
                            leading:
                                HStack {
                                    if !self.showDrawer {
                                    GeometryReader { geometry in
                                            Button(action: {
                                                withAnimation {
                                                    self.showDrawer.toggle()
                                                }
                                            }) {
                                                Image(systemName: "line.horizontal.3")
                                                    .frame(width: 24, height: 24)
                                                    .foregroundColor(Color.red)
                                            }
                                        }
                                        .ignoresSafeArea()
                                        .padding(8)
                                        .frame(width: 40, height: 40)
                                    }
                                },
                            trailing:
                                HStack {
                                    GeometryReader { g in
                                        Button(action: {
                                            withAnimation {
                                                self.showMenu.toggle()
                                            }
                                        }) {
                                            menuButton(geometry: g)
                                        }
                                    }
                                        .ignoresSafeArea()
                                        .padding(8)
                                        .frame(width: 40, height: 40)
                                    Menu {
                                        Button {
                                        } label: {
                                            Text("Linear")
                                            Image(systemName: "arrow.down.right.circle")
                                        }
                                        Button {
                                        } label: {
                                            Text("Radial")
                                            Image(systemName: "arrow.up.and.down.circle")
                                        }
                                    } label: {
                                         Text("Style")
                                         Image(systemName: "tag.circle")
                                    }
                                }
                        )
                    }
                    .sheet(isPresented: self.$showSheet) {
                        if self.showShareSheet {
                            ShareSheet(sharedItems: self.$itemsToShare) { success in
                                print("Done")
                            }
                        } else {
                            PhotoPicker(parent: self)
                        }
                    }
                }
            }
        }.environmentObject(currentScreenObject)
    }
    
    private func menuButton(geometry: GeometryProxy) -> some View {
        let frame = geometry.frame(in: CoordinateSpace.global)
        print("Frame \(frame)")
        DispatchQueue.global(qos: .background).async {
            DispatchQueue.main.async {
                self.menuTop = frame.minY + frame.height + 10
                self.menuRight = frame.minX + frame.width
                print("Set to \(self.menuTop)")
            }
        }
        return Image(systemName: "chevron.down.circle")
            .frame(width: 24, height: 24)
            .foregroundColor(Color.green)

        //.contentShape(Rectangle())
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

struct ContentView_Previews: PreviewProvider {
    @State static var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "Preview")
    static var previews: some View {
        let settings = Settings.shared
        settings.onboarded = true
        return Group {
            ContentView().environmentObject(settings).environmentObject(currentScreenObject).environmentObject(PhotoCollection(photos:[]))
            ContentView().environmentObject(settings).environmentObject(currentScreenObject).environmentObject(PhotoCollection(photos:[])).previewInterfaceOrientation(.portraitUpsideDown)
            ContentView().environmentObject(settings).environmentObject(currentScreenObject).environmentObject(PhotoCollection(photos:[]))
        }
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    var parent: ContentView?
    @EnvironmentObject var currentScreen: CurrentScreen
    
    func makeCoordinator() -> PhotoPicker.Coordinator {
        return Coordinator(parent: self)
    }
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<PhotoPicker>) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .savedPhotosAlbum
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
        
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent:PhotoPicker
        
        init(parent:PhotoPicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            picker.dismiss(animated: true, completion: nil)
            if let asset = info[.phAsset] as? PHAsset {
                let photo = Photo(asset: asset)
                photo.load(force: false) { success in
                    DispatchQueue.main.async {
                        self.parent.parent?.photos.photos = [photo]
                        if !photo.hasProof {
                            self.parent.currentScreen.currentScreen = "NoProofView"
                        } else {
                            self.parent.currentScreen.currentScreen = "ShareProofView"
                        }
                    }
                }
            }
        }
    }
}
