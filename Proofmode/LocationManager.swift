//
//  LocationManager.swift
//  Proofmode
//
//  Created by N-Pex on 2022-10-13.
//

import Foundation
import CoreMotion
import CoreLocation

class LocationManager: NSObject, CLLocationManagerDelegate {
    public static var shared: LocationManager?
    public var location: CLLocation?
    private var semaphore: DispatchSemaphore?
    private var authResultCallback: ((_ status: CLAuthorizationStatus) -> Void)?
    
    public lazy var cll:CLLocationManager = {
        var cll_ = CLLocationManager()
        cll_.delegate = self
        return cll_
    }()
    
    // Initialization
    private init(semaphore: DispatchSemaphore?, authResultCallback: ((_ status: CLAuthorizationStatus) -> Void)?) {
        self.semaphore = semaphore
        self.authResultCallback = authResultCallback
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = cll.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            cll.requestLocation();
        }
        authResultCallback?(status)
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            cll.requestLocation();
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        self.location = cll.location
        semaphore?.signal()
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        self.location = nil
        semaphore?.signal()
    }
    
    public static func getPermission(callback: @escaping (_ status: CLAuthorizationStatus) -> Void) {
        LocationManager.shared = LocationManager(semaphore: nil, authResultCallback: callback)
        LocationManager.shared?.cll.requestWhenInUseAuthorization()
    }
    
    public static func getLocation() -> CLLocation? {
        let semaphore = DispatchSemaphore(value: 0)
        var lm:LocationManager?
        DispatchQueue.main.async {
            lm = LocationManager(semaphore: semaphore, authResultCallback: nil)
            if let lm = lm {
                if lm.cll.authorizationStatus == .authorizedWhenInUse || lm.cll.authorizationStatus == .authorizedAlways {
                    lm.cll.requestLocation();
                }
            }
        }
        _ = semaphore.wait(timeout: .now().advanced(by: .seconds(60)))
        
        return lm?.location
    }
}
