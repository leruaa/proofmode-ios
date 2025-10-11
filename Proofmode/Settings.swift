//
//  Settings.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI
import Photos
import DeviceCheck
import LibProofMode
import AppTrackingTransparency
import AuthenticationServices

class Settings: ObservableObject {
    static let shared = Settings()
    static let defaults = UserDefaults(suiteName: "group.org.witness.proofmode.ios") ?? UserDefaults.standard
        
    // MARK: -
    @Published var onboarded: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.onboarded, defaultValue: false) {
        didSet { Settings.defaults.set(self.onboarded, forKey: Constants.SettingsKey.onboarded) }
    }
    @Published var isOn: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.backgroundModeIsOn, defaultValue: false) {
        didSet { Settings.defaults.set(self.isOn, forKey: Constants.SettingsKey.backgroundModeIsOn) }
    }
    @Published var optionNotary: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.notarization, defaultValue: Constants.SettingsDefault.notarization) {
        didSet { Settings.defaults.set(self.optionNotary, forKey: Constants.SettingsKey.notarization) }
    }
    @Published var optionLocation: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.location, defaultValue: Constants.SettingsDefault.location) {
        didSet {
            Settings.defaults.set(self.optionLocation, forKey: Constants.SettingsKey.location)
            if self.optionLocation {
                let cll = CLLocationManager()
                let authStatus = cll.authorizationStatus
                if authStatus == .notDetermined {
                    self.optionLocation = false
                    LocationManager.shared.getPermission { status in
                        if cll.authorizationStatus == .authorizedWhenInUse || status == .authorizedAlways {
                            self.optionLocation = true
                        }
                    }
                } else if cll.authorizationStatus != .authorizedAlways && cll.authorizationStatus != .authorizedWhenInUse {
                    // Reset, we don't have permission!
                    self.optionLocation = false
                }
            }
        }
    }
    @Published var optionPhone: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.phone, defaultValue: Constants.SettingsDefault.phone) {
        didSet {
            Settings.defaults.set(self.optionPhone, forKey: Constants.SettingsKey.phone)
            if self.optionPhone {
                let authStatus = ATTrackingManager.trackingAuthorizationStatus
                if authStatus == .notDetermined {
                    self.optionPhone = false
                    ATTrackingManager.requestTrackingAuthorization { status in
                        if status == .authorized {
                            self.optionPhone = true
                        }
                    }
                } else if authStatus != .authorized {
                    // Reset, we don't have permission!
                    self.optionPhone = false
                }
            }
        }
    }
    @Published var optionNetwork: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.network, defaultValue: Constants.SettingsDefault.network) {
        didSet { Settings.defaults.set(self.optionNetwork, forKey: Constants.SettingsKey.network) }
    }
    @Published var appIntegrityKey: String? = Settings.defaults.string(forKey: Constants.SettingsKey.appIntegrityKey) {
        didSet { Settings.defaults.set(self.appIntegrityKey, forKey: Constants.SettingsKey.appIntegrityKey) }
    }
    @Published var c2paEnabled: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.c2paEnabled, defaultValue: Constants.SettingsDefault.c2paEnabled) {
        didSet { Settings.defaults.set(self.c2paEnabled, forKey: Constants.SettingsKey.c2paEnabled) }
    }
    @Published var c2paBlockAI: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.c2paBlockAI, defaultValue: Constants.SettingsDefault.c2paBlockAI) {
        didSet { Settings.defaults.set(self.c2paBlockAI, forKey: Constants.SettingsKey.c2paBlockAI) }
    }
    @Published var c2paUseRemoteSigning: Bool = Settings.defaults.boolWithDefault(Constants.SettingsKey.c2paUseRemoteSigning, defaultValue: Constants.SettingsDefault.c2paUseRemoteSigning) {
        didSet { Settings.defaults.set(self.c2paUseRemoteSigning, forKey: Constants.SettingsKey.c2paUseRemoteSigning) }
    }
    @Published var c2paRemoteSigningServer: String = Settings.defaults.string(forKey: Constants.SettingsKey.c2paRemoteSigningServer) ?? "" {
        didSet { Settings.defaults.set(self.c2paRemoteSigningServer, forKey: Constants.SettingsKey.c2paRemoteSigningServer) }
    }
    @Published var c2paRemoteSigningServerToken: String = Settings.defaults.string(forKey: Constants.SettingsKey.c2paRemoteSigningServerToken) ?? "" {
        didSet { Settings.defaults.set(self.c2paRemoteSigningServerToken, forKey: Constants.SettingsKey.c2paRemoteSigningServerToken) }
    }
    @Published var c2paTSAServer: String = Settings.defaults.string(forKey: Constants.SettingsKey.c2paTSAServer) ?? "" {
        didSet { Settings.defaults.set(self.c2paTSAServer, forKey: Constants.SettingsKey.c2paTSAServer) }
    }
    
    var credentialsPrimary: String? {
        get {
            var prefCredsPrimary: String? = nil
            let group = DispatchGroup()
            if let userAccountId = KeyChain.shared.get(account: "userId") {
                group.enter()
                let provider = ASAuthorizationAppleIDProvider()
                provider.getCredentialState(forUserID: userAccountId) { credentialState, error in
                    switch credentialState {
                    case .authorized:
                        prefCredsPrimary = KeyChain.shared.get(account: "prefCredsPrimary")
                    default: break
                    }
                    group.leave()
                }
            }
            group.wait()
            return prefCredsPrimary
        }
        set {
            let _ = KeyChain.shared.set(val: newValue, account: "prefCredsPrimary")
            if newValue == nil {
                // Removed. Remove the userId as well.
                let _ = KeyChain.shared.delete(account: "userId")
            }
        }
    }

    // Initialization
    private init() {
        // Need to migrate to shared settings?
        if !onboarded && UserDefaults.standard.boolWithDefault(Constants.SettingsKey.onboarded, defaultValue: false) == true {
            onboarded = UserDefaults.standard.boolWithDefault(Constants.SettingsKey.onboarded, defaultValue: false)
            isOn = UserDefaults.standard.boolWithDefault(Constants.SettingsKey.backgroundModeIsOn, defaultValue: false)
            optionNotary = UserDefaults.standard.boolWithDefault(Constants.SettingsKey.notarization, defaultValue: Constants.SettingsDefault.notarization)
            optionLocation = UserDefaults.standard.boolWithDefault(Constants.SettingsKey.location, defaultValue: Constants.SettingsDefault.location)
            optionPhone = UserDefaults.standard.boolWithDefault(Constants.SettingsKey.phone, defaultValue: Constants.SettingsDefault.phone)
            optionNetwork = UserDefaults.standard.boolWithDefault(Constants.SettingsKey.network, defaultValue: Constants.SettingsDefault.network)
        }
        
        // Need an apple integrity key? Can be generated only if not running in extension.
        if !Bundle.main.bundlePath.hasSuffix(".appex") && appIntegrityKey == nil && DCAppAttestService.shared.isSupported {
            DCAppAttestService.shared.generateKey { keyId, error in
                guard error == nil else { return }
                DispatchQueue.main.async {
                    self.appIntegrityKey = keyId
                }
            }
        }
    }
}

struct optionNotaryKey: EnvironmentKey {
    static var defaultValue: Bool = false
}

struct assetKey: EnvironmentKey {
    static var defaultValue: PHAsset? = nil
}

extension EnvironmentValues {
    var optionNotary: Bool {
        get { self[optionNotaryKey.self] }
        set { self[optionNotaryKey.self] = newValue }
    }
    
    var asset: PHAsset? {
        get { self[assetKey.self] }
        set { self[assetKey.self] = newValue }
    }
}

extension UserDefaults {
    func boolWithDefault(_ key:String, defaultValue:Bool) -> Bool {
        if object(forKey: key) == nil {
            return defaultValue
        }
        return bool(forKey: key)
    }
    
    func reset() {
        removeObject(forKey: Constants.SettingsKey.onboarded)
        removeObject(forKey: Constants.SettingsKey.backgroundModeIsOn)
        removeObject(forKey: Constants.SettingsKey.notarization)
        removeObject(forKey: Constants.SettingsKey.location)
        removeObject(forKey: Constants.SettingsKey.phone)
        removeObject(forKey: Constants.SettingsKey.network)
        removeObject(forKey: Constants.SettingsKey.appIntegrityKey)
        removeObject(forKey: Constants.SettingsKey.c2paEnabled)
        removeObject(forKey: Constants.SettingsKey.c2paBlockAI)
    }
}
