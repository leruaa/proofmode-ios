//
//  Settings.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-15.
//

import SwiftUI
import Photos

class Settings: ObservableObject {
    static let shared = Settings()
    
    // MARK: -
    @Published var onboarded: Bool = UserDefaults.standard.boolWithDefault(UserDefaults.PREF_ONBOARDED, defaultValue: false) {
        didSet { UserDefaults.standard.set(self.onboarded, forKey: UserDefaults.PREF_ONBOARDED) }
    }
    @Published var isOn: Bool = UserDefaults.standard.boolWithDefault(UserDefaults.PREF_OPTION_ON, defaultValue: false) {
        didSet { UserDefaults.standard.set(self.isOn, forKey: UserDefaults.PREF_OPTION_ON) }
    }
    @Published var optionNotary: Bool = UserDefaults.standard.boolWithDefault(UserDefaults.PREF_OPTION_NOTARY, defaultValue: UserDefaults.PREF_OPTION_NOTARY_DEFAULT) {
        didSet { UserDefaults.standard.set(self.optionNotary, forKey: UserDefaults.PREF_OPTION_NOTARY) }
    }
    @Published var optionLocation: Bool = UserDefaults.standard.boolWithDefault(UserDefaults.PREF_OPTION_LOCATION, defaultValue: UserDefaults.PREF_OPTION_LOCATION_DEFAULT) {
        didSet {
            UserDefaults.standard.set(self.optionLocation, forKey: UserDefaults.PREF_OPTION_LOCATION)
            if self.optionLocation {
                let cll = CLLocationManager()
                let authStatus = cll.authorizationStatus
                if authStatus == .notDetermined {
                    self.optionLocation = false
                    LocationManager.getPermission { status in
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
    @Published var optionPhone: Bool = UserDefaults.standard.boolWithDefault(UserDefaults.PREF_OPTION_PHONE, defaultValue: UserDefaults.PREF_OPTION_PHONE_DEFAULT) {
        didSet { UserDefaults.standard.set(self.optionPhone, forKey: UserDefaults.PREF_OPTION_PHONE) }
    }
    @Published var optionNetwork: Bool = UserDefaults.standard.boolWithDefault(UserDefaults.PREF_OPTION_NETWORK, defaultValue: UserDefaults.PREF_OPTION_NETWORK_DEFAULT) {
        didSet { UserDefaults.standard.set(self.optionNetwork, forKey: UserDefaults.PREF_OPTION_NETWORK) }
    }
    
    // Initialization
    private init() {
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
    static let PREF_ONBOARDED = "onboarded"
    static let PREF_OPTION_ON = "isOn"
    static let PREF_OPTION_NOTARY = "autoNotarize"
    static let PREF_OPTION_LOCATION = "trackLocation"
    static let PREF_OPTION_PHONE = "trackDeviceId"
    static let PREF_OPTION_NETWORK = "trackMobileNetwork"
    
    static let PREF_OPTION_NOTARY_DEFAULT = true
    static let PREF_OPTION_LOCATION_DEFAULT = false
    static let PREF_OPTION_PHONE_DEFAULT = true
    static let PREF_OPTION_NETWORK_DEFAULT = true
    
    func boolWithDefault(_ key:String, defaultValue:Bool) -> Bool {
        if object(forKey: key) == nil {
            return defaultValue
        }
        return bool(forKey: key)
    }
}
