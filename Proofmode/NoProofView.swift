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
    @EnvironmentObject<PhotoCollection> var photos: PhotoCollection
    @Binding var currentScreen: String?
    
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
            
            Button(action: {
                self.buildProof(self.photos)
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
    }
    
    func buildProof(_ photos:PhotoCollection) {
        let completedOperation = BlockOperation {
            DispatchQueue.main.async {
                withAnimation {
                    self.currentScreen = "ShareProofView"
                }
            }
        }
        for photo in photos.photos {
            if photo.photoHash == nil {
                let op = PhotoProcessingOperation(photo: photo)
                completedOperation.addDependency(op)
                Proof.shared.processingQueue.addOperation(op)
            }
        }
        Proof.shared.processingQueue.addOperation(completedOperation)
    }
}

struct NoProofView_Previews: PreviewProvider {
    @State static var currentScreen:String? = "Preview"
    static var previews: some View {
        NoProofView(currentScreen: $currentScreen)
    }
}
