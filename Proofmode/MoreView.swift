//
//  MoreView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-04-14.
//

import SwiftUI
import LibProofMode

fileprivate enum DismissAction {
    case nothing
    case importMedia
    case sharePublicKey(key: String)
}

struct MoreView: View {
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.onSharePublicKey) var onSharePublicKey
    @Environment(\.onImportMedia) var onImportMedia
    @Environment(\.dismiss) private var dismiss
    @Environment(\.onNavigateToScreen) private var onNavigateToScreen
    
    @ScaledMetric(relativeTo: .body)
    private var imageWidth = 20
    @ScaledMetric(relativeTo: .body)
    private var imageHeight = 20
    
    //@Binding var navigationPath: [NavigationScreen]
    @State private var dismissAction: DismissAction = .nothing
    @State private var showSettings: Bool = false
    
    var body: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading) {
                
                Text("More")
                    .font(Font.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.leading)
                
                Button(action: {
                    self.dismissAction = .importMedia
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                            .frame(width: imageWidth, height: imageHeight)
                            .foregroundColor(.gray)
                        Text("Import media")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 8)
                }
                
                Button(action: {
                    withAnimation {
                        if let publicKeyString = Proof.shared.getPublicKeyString() {
                            self.dismissAction = .sharePublicKey(key: publicKeyString)
                            dismiss()
                        }
                    }
                }) {
                    HStack {
                        Image(systemName: "key")
                            .frame(width: imageWidth, height: imageHeight)
                            .foregroundColor(.gray)
                        Text("Share public key...")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 8)
                }
                
                Button(action: {
                    onNavigateToScreen?(.settings)
                }) {
                    HStack {
                        Image("ic_settings")
                            .resizable()
                            .padding(2)
                            .frame(width: imageWidth, height: imageHeight)
                            .foregroundColor(.gray)
                        Text("Settings")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 8)
                }
                .accessibilityIdentifier("more_settingsButton")
                
//                Button(action: { onNavigateToScreen?(.howItWorks) }) {
//                    HStack {
//                        Image("ic_how-it-works")
//                            .resizable()
//                            .padding(2)
//                            .frame(width: imageWidth, height: imageHeight)
//                            .foregroundColor(.gray)
//                        Text("How It Works")
//                            .font(.custom(Font.bodyFont, size: 13))
//                            .fontWeight(.regular)
//                            .foregroundColor(.gray)
//                            .multilineTextAlignment(.leading)
//                    }
//                    .padding(.top, 48)
//                }
                
                Button(action: { onNavigateToScreen?(.dataLegend) }) {
                    HStack {
                        Image("ic_data-legend")
                            .resizable()
                            .padding(2)
                            .frame(width: imageWidth, height: imageHeight)
                            .foregroundColor(.gray)
                        Text("Data Legend")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 48)
                }
                
                Button(action: { onNavigateToScreen?(.digitalSignatures) }) {
                    HStack {
                        Image("ic_digi-sig")
                            .resizable()
                            .padding(2)
                            .frame(width: imageWidth, height: imageHeight)
                            .foregroundColor(.gray)
                        Text("Digital Signatures")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 8)
                }                
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .customBackButton(title: "Back")
        .onDisappear {
            switch self.dismissAction {
            case .importMedia:
                self.onImportMedia?()
            case .sharePublicKey(let key):
                self.onSharePublicKey?(key)
            default: break
            }
            self.dismissAction = .nothing
        }
    }
}

struct MoreView_Previews: PreviewProvider {
    @State static var navigationPath: [NavigationScreen] = [.more]
    static var previews: some View {
        MoreView().environment(\.dynamicTypeSize, .xxxLarge).environment(\.onNavigateToScreen, { screen in
        })
    }
}
