//
//  DrawerView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI

struct DrawerView: View {
    @Binding var showDrawer: Bool
    @Binding var currentScreen: String?
    
    var body: some View {
        GeometryReader { geometry in
            VStack(alignment: .leading) {
                
                Text("PROOFMODE")
                .font(.custom(Font.titleFont, size: 13))
                .fontWeight(.bold)
                .foregroundColor(.accentColor)
                .multilineTextAlignment(.leading)
                
                HStack {
                    Image("ic_how-it-works")
                        .foregroundColor(.gray)
                        .imageScale(.large)
                    Text("How It Works")
                        .font(.custom(Font.bodyFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.leading)
                }
                .padding(.top, 8)
                .onTapGesture {
                    self.showScreen("HowItWorks")
                }
                
                HStack {
                    Image("ic_data-legend")
                        .foregroundColor(.gray)
                        .imageScale(.large)
                    Text("Data Legend")
                        .font(.custom(Font.bodyFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.leading)
                }
                .padding(.top, 8)
                .onTapGesture {
                    self.showScreen("DataLegend")
                }
                
                HStack {
                    Image("ic_digi-sig")
                        .foregroundColor(.gray)
                        .imageScale(.large)
                    Text("Digital Signatures")
                        .font(.custom(Font.bodyFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.leading)
                }
                .padding(.top, 8)
                .onTapGesture {
                    self.showScreen("DigitalSignatures")
                }
                
                HStack {
                    Image("ic_settings")
                        .foregroundColor(.gray)
                        .imageScale(.large)
                    Text("Settings")
                        .font(.custom(Font.bodyFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.leading)
                }
                .padding(.top, 8)
                .onTapGesture {
                    self.showScreen("Settings")
                }
                
                
                Spacer()
            }.padding(.top, geometry.safeAreaInsets.top)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .edgesIgnoringSafeArea([.leading, .trailing, .bottom])
    }
    
    func showScreen(_ screen:String) {
        self.currentScreen = screen
        self.showDrawer = false
    }
}

struct DrawerView_Previews: PreviewProvider {
    @State static var showDrawer = false
    @State static var currentScreen:String? = "Preview"
    static var previews: some View {
        DrawerView(showDrawer: $showDrawer, currentScreen: $currentScreen)
    }
}
