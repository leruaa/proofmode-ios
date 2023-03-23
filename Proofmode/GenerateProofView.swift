//
//  GenerateProofView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import SwiftUI
import Photos
import LibProofMode
import AppTrackingTransparency

struct GenerateProofView: View {
    @Environment(\.presentationMode) var mode: Binding<PresentationMode>
    @EnvironmentObject<CameraItems> var cameraItems: CameraItems
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @EnvironmentObject var currentScreen: CurrentScreen
    
    @State var operationText: String = ""
    @State var statusText: String = ""
    
    var body: some View {
        VStack(alignment: .center, spacing: 15) {
            Text(operationText)
                .font(.custom(Font.titleFont, size: 21))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle())
            Text(statusText)
                .font(.custom(Font.bodyFont, size: 15))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
            
            //            Text("If there is still no proof you can generate proof now. It may not reflect the time and location of when and where the media was created.")
            //                .font(.custom(Font.bodyFont, size: 13))
            //                .fontWeight(.regular)
            //                .foregroundColor(.black)
            //                .multilineTextAlignment(.center)
            //                .padding()
            
        }.padding(EdgeInsets(top: 10, leading: 0, bottom: 60, trailing: 0))
            .navigationBarBackButtonHidden(true)
            .navigationBarItems(trailing:
                                    HStack {
                Button(action: {
                    withAnimation {
                        self.mode.wrappedValue.dismiss()
                    }
                }) {
                    Image(systemName: "xmark")
                        .imageScale(.large)
                }
                
            }
            )
            .onAppear {
                saveCameraItems()
            }
    }
    
    func saveCameraItems() {
//        // Start by saving the camera items
//        self.statusText = ""
//        let unsavedCameraItems = self.cameraItems.cameraItems.filter({ cameraItem in
//            return cameraItem.mediaItem == nil //&& !cameraItem.mediaItemFailed
//        })
//        if unsavedCameraItems.count > 0 {
//            operationText = "Saving media"
//
//            // Start by saving
//            var items:[MediaItem] = []
//            DispatchQueue.global().async {
//                let operationQueue = OperationQueue()
//                operationQueue.maxConcurrentOperationCount = 1 // Serial, important since we use a semaphore
//                var countDone = 0
//                var countFailed = 0
//                let operations = unsavedCameraItems.map { cameraItem in
//                    return BlockOperation {
////                        if let item = cameraItem.asMediaItem() {
////                            items.append(item)
////                            countDone += 1
////                        } else {
////                            countFailed += 1
////                        }
////                        if countFailed > 0 {
////                            self.statusText = "\(countDone + countFailed) of \(self.cameraItems.cameraItems.count) (\(countFailed) failed)"
////                        } else {
////                            self.statusText = "\(countDone) of \(cameraItems.cameraItems.count)"
////                        }
//                    }
//                }
//                operationQueue.addOperations(operations, waitUntilFinished: true)
//                DispatchQueue.main.async {
//                    self.mediaItems.mediaItems = self.cameraItems.cameraItems.filter({ cameraItem in
//                        return cameraItem.mediaItem != nil
//                    }).map({ cameraItem in
//                        return cameraItem.mediaItem!
//                    })
//                    buildProof()
//                }
//            }
//        } else if self.cameraItems.cameraItems.count > 0 {
//            // All camera items processed.
////            self.mediaItems.mediaItems = self.cameraItems.cameraItems.filter({ cameraItem in
////                return cameraItem.mediaItem != nil
////            }).map({ cameraItem in
////                return cameraItem.mediaItem!
////            })
//            buildProof()
//        } else {
//            // No camera items given, jump straight to buildProof
//            buildProof()
//        }
    }
    
    func buildProof() {
        operationText = "Generating Proof"
        statusText = ""
        let unprocessedItems = self.mediaItems.mediaItems.filter({ mediaItem in
            return !mediaItem.hasProof && !mediaItem.isGeneratingProof
        })
        if unprocessedItems.count > 0 {
            // If deviceID setting is "on" but we have no permissiojn, ask!
            if Settings.shared.optionPhone, ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
                ATTrackingManager.requestTrackingAuthorization { status in
                    DispatchQueue.main.async {
                        if status != .authorized {
                            Settings.shared.optionPhone = false
                        }
                        buildProof() // Iterate back, without option phone
                    }
                }
                return
            }
            var countDone = 0
            for mediaItem in unprocessedItems {
                Proof.shared.process(mediaItem: mediaItem, options: Settings.shared.toProofGenerationOptions()) { _ in
                    countDone += 1
                    statusText = "\(countDone) of \(self.mediaItems.mediaItems.count)"
                }
            }
            Proof.shared.whenDone {
                proofBuilt()
            }
        } else {
            DispatchQueue.main.async {
                proofBuilt()
            }
        }
    }
    
    func proofBuilt() {
        self.currentScreen.currentScreen = "ShareProofView";
    }
}

struct GenerateProofView_Previews: PreviewProvider {
    @StateObject static var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "GenerateProofView")
    static var previews: some View {
        GenerateProofView().environmentObject(currentScreenObject)
    }
}
