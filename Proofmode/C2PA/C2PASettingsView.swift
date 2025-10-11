//
//  C2PASettingsView.swift
//  Proofmode
//
//  Created by N-Pex on 2025-10-10.
//

import SwiftUI
import AuthenticationServices


struct C2PASettingsView: View {
    // MARK: - State Variables
    @State private var accountPickerDelegate: AccountPickerDelegate? = nil
    
    @StateObject var settings: Settings = Settings.shared
    
    var body: some View {
        Form {
            Section {
                Toggle(isOn: $settings.c2paEnabled) {
                    Text("Enable C2PA")
                    Text("Add Content Credentials (C2PA) to photos and videos")
                }
            }
            
            Section {
                Toggle(isOn: $settings.c2paBlockAI) {
                    Text("Block AI")
                    Text("Flag to not be used for machine learning training")
                }
            }
            
            Section(header: Text("Remote signing")) {
                Toggle("Use remote signing", isOn: $settings.c2paUseRemoteSigning)
                LabeledContent {
                    TextField("Remote signing URL", text: $settings.c2paRemoteSigningServer, prompt: Text("optional custom server").foregroundColor(.gray)
                    )
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disabled(!settings.c2paUseRemoteSigning)
                } label: {
                  Text("Server")
                }
                if !settings.c2paRemoteSigningServer.isEmpty {
                    LabeledContent {
                        TextField("Remote signing token", text: $settings.c2paRemoteSigningServerToken, prompt: Text("authentication token").foregroundColor(.gray)
                        )
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disabled(!settings.c2paUseRemoteSigning)
                    } label: {
                        Text("Token")
                    }
                }
            }
            
            Section(header: Text("Timestamp server")) {
                TextField("Timestamp server", text: $settings.c2paTSAServer, prompt: Text(Constants.Signing.tsaUrl).foregroundColor(.gray)
                )
                    .textContentType(.URL)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
            }
            
        }
        .navigationTitle("C2PA Settings")
        .onChange(of: settings.c2paEnabled) { newValue in
            if newValue {
                //                selectAccountForCR()
            } else {
                //                forgetAccountForCR()
                Settings.shared.c2paBlockAI = Constants.SettingsDefault.c2paBlockAI
            }
        }
    }
    
    private func selectAccountForCR() {
        let provider = ASAuthorizationAppleIDProvider()
        if Settings.shared.credentialsPrimary != nil {
            // Already set!
            return
        }
        if accountPickerDelegate == nil {
            accountPickerDelegate = AccountPickerDelegate(parent: self)
        }
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = accountPickerDelegate
        controller.performRequests()
    }
    
    private func forgetAccountForCR() {
        Settings.shared.credentialsPrimary = nil
    }
    
}

class AccountPickerDelegate: NSObject, ASAuthorizationControllerDelegate {
    var parent: C2PASettingsView?
    init(parent: C2PASettingsView) {
        self.parent = parent
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        switch authorization.credential {
        case let appleIDCredential as ASAuthorizationAppleIDCredential:
            let userIdentifier = appleIDCredential.user
            let name = appleIDCredential.fullName
            let email = appleIDCredential.email
            var namePart = ""
            if let name = name {
                namePart = name.formatted()
            }
            let emailPart = email != nil ? (namePart.count > 0 ? " (\(email!)" : email!) : ""
            let _ = KeyChain.shared.set(val: userIdentifier, account: "userId")
            Settings.shared.credentialsPrimary = namePart + emailPart
            
        default:
            break
        }
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        Settings.shared.credentialsPrimary = nil
    }
}

#Preview {
    C2PASettingsView()
}
