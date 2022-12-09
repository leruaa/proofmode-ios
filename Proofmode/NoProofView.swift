//
//  NoProofView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import SwiftUI
import Photos

struct NoProofView: View {
    @Environment(\.presentationMode) var mode: Binding<PresentationMode>
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @EnvironmentObject var currentScreen: CurrentScreen
    
    @State var generatingProof: Bool = false
    
    var body: some View {
        VStack(alignment: .center, spacing: 15) {
            Text("No proof exists yet. Try again in one minute.")
                .font(.custom(Font.titleFont, size: 21))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
            
            Text("If there is still no proof you can generate proof now. It may not reflect the time and location of when and where the media was created.")
                .font(.custom(Font.bodyFont, size: 13))
                .fontWeight(.regular)
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .padding()
            
            if generatingProof {
                Button(action: {
                }) {
                    HStack {
                        Text("Generating Proof...")
                            .font(Font.system(size: 13).smallCaps())
                            .foregroundColor(.gray)
                        
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    }
                    .padding(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 15)
                            .stroke(Color.black, lineWidth: 2)
                            .frame(height: 30))
                }.frame(height: 30)
                
            } else {
                Button(action: {
                    DispatchQueue.global(qos: .userInteractive).async {
                        self.buildProof(self.mediaItems)
                    }
                }) {
                    Text("Generate Proof")
                        .font(Font.system(size: 13).smallCaps())
                        .foregroundColor(.black)
                        .padding(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(Color.black, lineWidth: 2)
                                .frame(height: 30)
                        )
                }.frame(height: 30)
            }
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
                checkIfBuildingProof()
            }
    }

    func checkIfBuildingProof() {
        if self.mediaItems.mediaItems.contains(where: { mediaItem in
            mediaItem.isGeneratingProof
        }) {
            self.generatingProof = true
            let completedOperation = BlockOperation {
                DispatchQueue.main.async {
                    proofBuilt()
                }
            }
            Proof.shared.processingQueue.addOperation(completedOperation)
        } else if self.mediaItems.mediaItems.allSatisfy({$0.hasProof}) {
            DispatchQueue.main.async {
                proofBuilt()
            }
        }
    }
    
    func buildProof(_ mediaItems:MediaItemCollection) {
        self.generatingProof = true
        let completedOperation = BlockOperation {
            DispatchQueue.main.async {
                proofBuilt()
            }
        }
        for mediaItem in mediaItems.mediaItems {
            if mediaItem.mediaItemHash == nil {
                let _ = Proof.shared.processingQueue.process(mediaItem: mediaItem)
            }
        }
        Proof.shared.processingQueue.addOperation(completedOperation)
    }
    
    func proofBuilt() {
        self.generatingProof = false
        self.currentScreen.currentScreen = "ShareProofView";
    }
}

struct NoProofView_Previews: PreviewProvider {
    @StateObject static var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "NoProofView")
    static var previews: some View {
        NoProofView().environmentObject(currentScreenObject)
    }
}
