//
//  Date+Proofmode.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-23.
//

import UIKit

extension Date {
    func isToday() -> Bool {
        return Calendar.current.isDateInToday(self)
    }
    
    /**
     Return true if date is from the last 24-hour period
     */
    func isFromLatestDay() -> Bool {
        return self.timeIntervalSinceNow <= 60 * 60 * 24
    }
}
