//
//  DeviceInfo.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-22.
//

import UIKit
import CoreTelephony
import AdSupport
import CryptoKit

class DeviceInfo {
   
    public static func getDeviceId() -> String {
        let uuid = ASIdentifierManager.shared().advertisingIdentifier
        let md5 = Insecure.MD5.hash(data: uuid.uuidString.data(using: .utf8)!)
        let val = abs(md5.hashValue)
        return String(val, radix: 36, uppercase: false)
    }

    public static func getVendorIdentifier() -> String {
        if let uuid = UIDevice.current.identifierForVendor {
            let md5 = Insecure.MD5.hash(data: uuid.uuidString.data(using: .utf8)!)
            let val = abs(md5.hashValue)
            return String(val, radix: 36, uppercase: false)
        }
        return ""
    }
    
    public static func getDeviceInfo(device:Device) -> String? {
        switch device {
        case .DEVICE_IP_ADDRESS_IPV4:
            return getIP(false)
        case .DEVICE_IP_ADDRESS_IPV6:
            return getIP(true)
        case .DEVICE_DATA_TYPE:
            return getDataType()
        default:
            return nil
        }
    }
    
    // Adapted from https://stackoverflow.com/questions/44541280/get-ipaddress-of-iphone-or-ipad-device-using-swift-3/44542228
    private static func getIP(_ v6:Bool) -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>? = nil
        if getifaddrs(&ifaddr) == 0 {
            
            var ptr = ifaddr
            while ptr != nil {
                defer { ptr = ptr?.pointee.ifa_next } // memory has been renamed to pointee in swift 3 so changed memory to pointee
                
                let interface = ptr?.pointee
                let addrFamily = interface?.ifa_addr.pointee.sa_family
                if addrFamily == UInt8(v6 ? AF_INET6 : AF_INET) {
                    if let cname = interface?.ifa_name, String(cString: cname) == "en0" {  // String.fromCString() is deprecated in Swift 3. So use the following code inorder to get the exact IP Address.
                        var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                        getnameinfo(interface?.ifa_addr, socklen_t((interface?.ifa_addr.pointee.sa_len)!), &hostname, socklen_t(hostname.count), nil, socklen_t(0), NI_NUMERICHOST)
                        address = String(cString: hostname)
                    }
                    
                }
            }
            freeifaddrs(ifaddr)
        }
        return address
    }
    
    private static func getDataType()->String {
                let networkInfo = CTTelephonyNetworkInfo()
        let carrierType = networkInfo.serviceCurrentRadioAccessTechnology
        return ""
    }
    
    public enum Device {
        case DEVICE_TYPE, DEVICE_SYSTEM_NAME, DEVICE_VERSION, DEVICE_SYSTEM_VERSION, DEVICE_TOKEN,
        /**
         *
         */
        DEVICE_NAME, DEVICE_UUID, DEVICE_MANUFACTURE, IPHONE_TYPE,
        /**
         *
         */
        CONTACT_ID, DEVICE_LANGUAGE, DEVICE_TIME_ZONE, DEVICE_LOCAL_COUNTRY_CODE,
        /**
         *
         */
        DEVICE_CURRENT_YEAR, DEVICE_CURRENT_DATE_TIME, DEVICE_CURRENT_DATE_TIME_ZERO_GMT,
        /**
         *
         */
        DEVICE_HARDWARE_MODEL, DEVICE_NUMBER_OF_PROCESSORS, DEVICE_LOCALE, DEVICE_NETWORK, DEVICE_NETWORK_TYPE,
        /**
         *
         */
        DEVICE_IP_ADDRESS_IPV4, DEVICE_IP_ADDRESS_IPV6, DEVICE_MAC_ADDRESS, DEVICE_TOTAL_CPU_USAGE,
        /**
         *
         */
        DEVICE_TOTAL_MEMORY, DEVICE_FREE_MEMORY, DEVICE_USED_MEMORY,
        /**
         *
         */
        DEVICE_TOTAL_CPU_USAGE_USER, DEVICE_TOTAL_CPU_USAGE_SYSTEM,
        /**
         *
         */
        DEVICE_TOTAL_CPU_IDLE, DEVICE_IN_INCH,
        
        DEVICE_DATA_TYPE
                
        ;
    }
}
