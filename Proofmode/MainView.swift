//
//  MainView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI

struct MainView: View {
    @EnvironmentObject var settings: Settings
    @EnvironmentObject var currentScreen: CurrentScreen
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                if (self.settings.isOn) {
                    
                    // Make a ZStack to crop out the bottom part of the image.
                    ZStack {
                        ZStack(alignment: .top) {
                            Image("img_home-on")
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .clipped()
                        }.frame(width: geo.size.width, height: geo.size.height * 1.5, alignment: .top)
                            .clipped()
                    }.frame(width: geo.size.width, height: geo.size.height * 1, alignment: .top)
                    
                    VStack {
                        VStack {
                            Spacer()
                            Text("PROOFMODE IS ON AND CAPTURING DATA")
                                .font(Font.custom("Hurme Geometric Sans 1", size: 24))
                                .multilineTextAlignment(.center)
                                .padding(EdgeInsets(top: 0, leading: 50, bottom: 20, trailing: 50))
                            Button(action: {
                                self.setProofmodeActive(false)
                            }) {
                                Image("ic_toggle-on")
                            }
                            .accentColor(.gray)
                        }
                        .frame(width: geo.size.width, height: geo.size.height * 0.4)
                        
                        Spacer()
                        Button(action: {
                            self.currentScreen.currentScreen = "Settings"
                        }) {
                            VStack {
                                Image("ic_settings").resizable()
                                    .accentColor(Color("colorDarkGray"))
                                    .frame(width: 32, height: 32, alignment: .center)
                                Text("Change my settings")
                                    .font(Font.custom(Font.titleFont, size: 12).smallCaps())
                                    .foregroundColor(Color("colorDarkGray"))
                            }
                        }
                        .accentColor(.gray)
                        Spacer()
                        Spacer()
                    }
                } else {
                    ZStack {
                        ZStack(alignment: .top) {
                            Image("img_home-off")
                                .resizable(capInsets: EdgeInsets(top: 0, leading: 50, bottom: 0, trailing: 50), resizingMode: .stretch)
                                .aspectRatio(contentMode: .fill)
                                .background(Color.black)
                        }.frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                        }.frame(width: geo.size.width, height: geo.size.height, alignment: .top).background(Color.red)
                    
                    VStack {
                    VStack {
                        Spacer()
                        Text("PROOFMODE IS OFF AND NOT CAPTURING DATA")
                            .font(Font.custom("Hurme Geometric Sans 1", size: 24))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(EdgeInsets(top: 0, leading: 50, bottom: 20, trailing: 50))
                        Button(action: {
                            self.setProofmodeActive(true)
                        }) {
                            Image("ic_toggle-off")
                        }
                        .accentColor(.white)
                    }
                    .frame(width: geo.size.width, height: geo.size.height * 0.4)
                        
                        Spacer()
                        Spacer()
                        VStack(alignment: .center, spacing: 8) {
                                Image(systemName: "heart.fill").resizable()
                                    .resizable()
                                    .foregroundColor(Color("colorAccent"))
                                    .frame(width: 16, height: 16, alignment: .center)
                                Text("WE CARE ABOUT YOUR PRIVACY")
                                    .font(Font.custom(Font.titleFont, size: 13).smallCaps())
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                Text("ProofMode captures your phone’s identity by default. If you’re not comfortable with this, go to settings to turn it off.")
                                    .font(Font.custom(Font.titleFont, size: 13))
                                    .fontWeight(.regular)
                                    .foregroundColor(.white)
                        }.padding()
                        Spacer()
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
    }
    
    func setProofmodeActive(_ active:Bool) {
        withAnimation {
            self.settings.isOn = active
        }
    }
}

struct MainView_Previews: PreviewProvider {
    @State static var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "Preview")
    static var previews: some View {
        let settings = Settings.shared
        settings.isOn = false
        return MainView().environmentObject(settings).environmentObject(currentScreenObject)
    }
}
