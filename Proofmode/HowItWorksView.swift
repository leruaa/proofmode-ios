//
//  HowItWorksView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI

struct Page {
    var step: String
    var title: String
    var imageName: String
    var content: String
}

struct HowItWorksView: View {
    @Environment(\.presentationMode) var mode: Binding<PresentationMode>
    
    @State var onboarding: Bool
    @State var currentIndex = 0
    @State var dragOffset: CGFloat = 0.0
    
    var pages = [
        Page(step: "Step 1", title: "Getting proof is easy. Once ProofMode is on, use your camera as usual.", imageName: "ill_tut01", content: "ProofMode works in the background to generate and save proof. You don\'t have to do anything special!"),
        Page(step: "Step 2", title: "Once you’ve taken a photo or video, find it in your camera gallery to share it.", imageName: "ill_tut02", content: "Select a photo, tap the share icon and choose ‘Share Proof’."),
        Page(step: "Step 3", title: "Before you send, choose what level of proof to share.", imageName: "ill_tut03", content: "You\'re always in control. Basic shares minimal info to prove your media exists. Robust shares everything captured."),
        Page(step: "Step 4", title: "Then choose how to send it.", imageName: "ill_tut04", content: "You can share lots of ways, from email to messaging services like WhatsApp!"),
    ]
    
    init(onboarding: Bool) {
        _onboarding = State(initialValue: onboarding)
        if onboarding {
            pages.insert(Page(step: "welcome", title: "Welcome", imageName: "ill_tut01", content: "ProofMode"), at: 0)
        }
    }
    
    var title:String {
        self.pages[self.currentIndex].step
    }
    
    var body: some View {
        VStack {
            GeometryReader { geometry in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .center, spacing: 0) {
                        ForEach(0..<self.pages.count) { index in
                            if self.pages[index].step == "welcome" {
                                WelcomeView()
                                    .frame(width: geometry.size.width, height: geometry.size.height - 60)
                            } else {
                                PageView(page: self.pages[index])
                                    .frame(width: geometry.size.width, height: geometry.size.height - 60)
                            }
                        }
                    }
                }
                .content
                .padding(.top, geometry.safeAreaInsets.top)
                .offset(x: self.dragOffset + CGFloat(self.currentIndex) * -geometry.size.width)
                .frame(width: geometry.size.width, alignment: .leading)
            }
            
            ZStack {
                HStack(spacing: 8) {
                    ForEach((self.onboarding ? 1 : 0)..<self.pages.count) { index in
                        PageIndicator(isSelected: Binding<Bool>(get: { self.currentIndex == index }, set: { _ in })) {
                            withAnimation {
                                self.currentIndex = index
                            }
                        }
                    }
                }
                
                HStack {
                    Spacer()
                    Button(action: {
                        if self.currentIndex < (self.pages.count - 1) {
                            withAnimation {
                                self.currentIndex += 1
                            }
                        } else {
                            // Done
                            self.mode.wrappedValue.dismiss()
                        }
                    }) {
                        Image(systemName: "chevron.right")
                            .resizable()
                            .scaledToFit()
                            .accentColor(.black)
                    }
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 10)
                }
            }.padding(.bottom, 10)
        }
        .background(Color("colorOnboardingBackground"))
        .edgesIgnoringSafeArea(.all)
        .navigationBarTitle(LocalizedStringKey(self.title), displayMode: .inline)
        .navigationBarBackButtonHidden(self.onboarding)
        .gesture(
            DragGesture()
                .onChanged {
                    if self.currentIndex > 0 && $0.translation.width > 0 {
                        self.dragOffset = $0.translation.width
                    } else if self.currentIndex < (self.pages.count - 1) && $0.translation.width < 0 {
                        self.dragOffset = $0.translation.width
                    }
            }
            .onEnded{ value in
                //self.handleDrag()
            }
        )
    }
    
    func handleDrag() {
        if self.onboarding, self.currentIndex > 1, self.dragOffset > 30 {
            withAnimation {
                self.dragOffset = 0
                self.currentIndex -= 1
            }
        } else if self.onboarding, self.currentIndex > 1, self.currentIndex < (self.pages.count - 1), self.dragOffset < -30 {
            withAnimation {
                self.dragOffset = 0
                self.currentIndex += 1
            }
        } else if !self.onboarding, self.currentIndex > 0 && self.dragOffset > 30 {
            withAnimation {
                self.dragOffset = 0
                self.currentIndex -= 1
            }
        } else if !self.onboarding, self.currentIndex < (self.pages.count - 1) && self.dragOffset < -30 {
            withAnimation {
                self.dragOffset = 0
                self.currentIndex += 1
            }
        } else {
            withAnimation {
                self.dragOffset = 0
            }
        }
    }
}

struct WelcomeView: View {
    var body: some View {
        VStack(alignment: .center, spacing: 15) {
            Text("Title")
                .font(.custom(Font.titleFont, size: 21))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
            
            Text("content")
                .font(.custom(Font.bodyFont, size: 13))
                .fontWeight(.regular)
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .padding()
            
            Image("img_home-off")
                .resizable()
                .aspectRatio(contentMode: .fill)
        }
        .padding(EdgeInsets(top: 10, leading: 0, bottom: 60, trailing: 0))
    }
}


struct PageView: View {
    var page: Page
    
    var body: some View {
        VStack(alignment: .center, spacing: 15) {
            Text(self.page.title)
                .font(.custom(Font.titleFont, size: 21))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
            
            Text(self.page.content)
                .font(.custom(Font.bodyFont, size: 13))
                .fontWeight(.regular)
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .padding()
            
            Image(self.page.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
        }
        .padding(EdgeInsets(top: 10, leading: 0, bottom: 60, trailing: 0))
    }
}

struct PageIndicator: View {
    @Binding var isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: {
            self.action()
        }) {
            ZStack {
                Circle().fill(self.isSelected ? Color("colorPrimary") : .white)
                    .frame(width: 9, height: 9)
                Circle().stroke(Color("colorPrimary"))
                    .frame(width: 9, height: 9)
            }
        }
    }
}

struct HowItWorksView_Previews: PreviewProvider {
    static var previews: some View {
        HowItWorksView(onboarding: true)
    }
}
