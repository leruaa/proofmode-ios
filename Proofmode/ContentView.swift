//
//  ContentView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI
import MobileCoreServices
import Photos

struct ContentView: View {
    @EnvironmentObject<PhotoCollection> var photos: PhotoCollection
    @EnvironmentObject var settings: Settings
    
    @State var showDrawer = false
    @State var currentScreen:String? = "Home"
    @State var showPhotoPicker = false
    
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
        
        return
            ZStack {
                if !self.settings.onboarded {
                    NavigationView {
                        GeometryReader { geometry in
                            HowItWorksView(onboarding: true)
                        }
                    }
                } else {
                    NavigationView {
                        GeometryReader { geometry in
                            
                            ZStack(alignment: .leading) {
                                MainView(currentScreen: self.$currentScreen)
                                    .disabled(self.showDrawer ? true : false)
                                    .zIndex(0)
                                if self.showDrawer {
                                    Text("")
                                        .frame(width: geometry.size.width, height: geometry.size.height)
                                        .background(Color.black.opacity(0.4))
                                        .gesture(closeDrawerTap)
                                        .zIndex(2)
                                    
                                    DrawerView(showDrawer: self.$showDrawer, currentScreen: self.$currentScreen)
                                        .frame(width: geometry.size.width/2)
                                        .transition(.move(edge: .leading))
                                        .accentColor(Color("colorAccent"))
                                        .zIndex(3)
                                }
                                
                                // Links from drawer menu (invisible, just for navigation)
                                NavigationLink(destination: HowItWorksView(onboarding: false), tag: "HowItWorks", selection: self.$currentScreen) {
                                    EmptyView()
                                }
                                NavigationLink(destination: DataLegendView(), tag: "DataLegend", selection: self.$currentScreen) {
                                    EmptyView()
                                }
                                NavigationLink(destination: DigitalSignaturesView(), tag: "DigitalSignatures", selection: self.$currentScreen) {
                                    EmptyView()
                                }
                                NavigationLink(destination: SettingsView(), tag: "Settings", selection: self.$currentScreen) {
                                    EmptyView()
                                }
                                NavigationLink(destination: NoProofView(currentScreen: self.$currentScreen).environmentObject(self.photos), tag: "NoProofView", selection: self.$currentScreen) {
                                    EmptyView()
                                }
                                NavigationLink(destination: ShareProofView().environmentObject(self.photos), tag: "ShareProofView", selection: self.$currentScreen) {
                                    EmptyView()
                                }
                            }
                            .edgesIgnoringSafeArea(.all)
                            .gesture(drag)
                        }
                            
                        .navigationBarTitle("", displayMode: .inline)
                        .navigationBarItems(leading:
                            HStack {
                                if !self.showDrawer {
                                    Button(action: {
                                        withAnimation {
                                            self.showDrawer.toggle()
                                        }
                                    }) {
                                        Image(systemName: "line.horizontal.3")
                                            .imageScale(.large)
                                    }
                                }
                            },
                                            trailing:
                            HStack {
                                Button(action: {
                                    withAnimation {
                                        self.showDrawer = false
                                        self.showPhotoPicker.toggle()
                                    }
                                }) {
                                    Image(systemName: "lock.shield")
                                        .imageScale(.large)
                                }
                        })
                    }.sheet(isPresented: self.$showPhotoPicker) {
                        PhotoPicker(parent: self, currentScreen: self.$currentScreen)
                    }
                }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    var parent: ContentView?
    @Binding var currentScreen: String?
    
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
                    self.parent.parent?.photos.photos = [photo]
                    if !photo.hasProof {
                        self.parent.currentScreen = "NoProofView"
                    } else {
                        self.parent.currentScreen = "ShareProofView"
                    }
                }
            }
        }
    }
}
