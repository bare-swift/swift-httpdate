// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// An HTTP timestamp: whole seconds in UTC, from 1970 to 9999.
///
/// Parse one from a header with ``init(_:)-(String)``, which accepts the
/// preferred IMF-fixdate (`Sun, 06 Nov 1994 08:49:37 GMT`) and the legacy
/// RFC 850 and asctime forms. ``description`` always formats IMF-fixdate.
/// Convert to and from Unix time with ``secondsSinceEpoch`` and
/// ``init(secondsSinceEpoch:)-(UInt64)``.
///
/// Dates compare by the instant they name. The value is 8 bytes.
public struct HTTPDate: Sendable, Hashable, Comparable, CustomStringConvertible {
    // `year` first keeps the layout at 8 bytes, as the crate's size test expects.
    /// 1970...9999
    var year: UInt16
    /// 0...59
    var sec: UInt8
    /// 0...59
    var min: UInt8
    /// 0...23
    var hour: UInt8
    /// 1...31
    var day: UInt8
    /// 1...12
    var mon: UInt8
    /// 1...7, Monday is 1
    var wday: UInt8

    init(sec: UInt8, min: UInt8, hour: UInt8, day: UInt8, mon: UInt8, year: UInt16, wday: UInt8) {
        self.year = year
        self.sec = sec
        self.min = min
        self.hour = hour
        self.day = day
        self.mon = mon
        self.wday = wday
    }

    /// The first instant an HTTP date cannot hold: 10000-01-01T00:00:00Z.
    static let limit: UInt64 = 253_402_300_800

    /// Creates the date for a Unix time.
    ///
    /// - Throws: ``HTTPDateError/outOfRange`` for a time in the year 10000 or later.
    public init(secondsSinceEpoch: UInt64) throws(HTTPDateError) {
        guard secondsSinceEpoch < Self.limit else { throw .outOfRange }
        self.init(validSeconds: secondsSinceEpoch)
    }

    /// Creates the date for a Unix time that may be negative.
    ///
    /// - Throws: ``HTTPDateError/outOfRange`` before 1970 or in the year 10000 or later.
    public init(secondsSinceEpoch: Int64) throws(HTTPDateError) {
        guard secondsSinceEpoch >= 0 else { throw .outOfRange }
        try self.init(secondsSinceEpoch: UInt64(secondsSinceEpoch))
    }

    /// The crate's `From<SystemTime>`: a civil-from-days conversion counted
    /// from 2000-03-01, the day after a 400-year cycle's leap day.
    init(validSeconds secsSinceEpoch: UInt64) {
        let leapoch: Int64 = 11017
        let daysPer400Y: Int64 = 365 * 400 + 97
        let daysPer100Y: Int64 = 365 * 100 + 24
        let daysPer4Y: Int64 = 365 * 4 + 1

        let days = Int64(secsSinceEpoch / 86400) - leapoch
        let secsOfDay = secsSinceEpoch % 86400

        var qcCycles = days / daysPer400Y
        var remdays = days % daysPer400Y
        if remdays < 0 {
            remdays += daysPer400Y
            qcCycles -= 1
        }

        var cCycles = remdays / daysPer100Y
        if cCycles == 4 { cCycles -= 1 }
        remdays -= cCycles * daysPer100Y

        var qCycles = remdays / daysPer4Y
        if qCycles == 25 { qCycles -= 1 }
        remdays -= qCycles * daysPer4Y

        var remyears = remdays / 365
        if remyears == 4 { remyears -= 1 }
        remdays -= remyears * 365

        var year = 2000 + remyears + 4 * qCycles + 100 * cCycles + 400 * qcCycles

        let months: [Int64] = [31, 30, 31, 30, 31, 31, 30, 31, 30, 31, 31, 29]
        var mon: Int64 = 0
        for monLen in months {
            mon += 1
            if remdays < monLen { break }
            remdays -= monLen
        }
        let mday = remdays + 1
        if mon + 2 > 12 {
            year += 1
            mon -= 10
        } else {
            mon += 2
        }

        var wday = (3 + days) % 7
        if wday <= 0 { wday += 7 }

        self.init(
            sec: UInt8(secsOfDay % 60),
            min: UInt8((secsOfDay % 3600) / 60),
            hour: UInt8(secsOfDay / 3600),
            day: UInt8(mday),
            mon: UInt8(mon),
            year: UInt16(year),
            wday: UInt8(wday))
    }

    /// The Unix time of this date. The crate's `From<HttpDate> for SystemTime`.
    public var secondsSinceEpoch: UInt64 {
        let y = UInt64(year)
        let leapYears = ((y - 1) - 1968) / 4 - ((y - 1) - 1900) / 100 + ((y - 1) - 1600) / 400
        let monthStart: [UInt64] = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
        var ydays = monthStart[Int(mon) - 1] + UInt64(day) - 1
        if isLeapYear(year) && mon > 2 { ydays += 1 }
        let days = (y - 1970) * 365 + leapYears + ydays
        return UInt64(sec) + UInt64(min) * 60 + UInt64(hour) * 3600 + days * 86400
    }

    /// Whether every field is in range and names a real day of the right weekday.
    var isValid: Bool {
        sec < 60 && min < 60 && hour < 24 && day > 0 && day < 32 && mon > 0 && mon <= 12
            && year >= 1970 && year <= 9999
            && HTTPDate(validSeconds: secondsSinceEpoch) == self
    }

    public static func < (lhs: HTTPDate, rhs: HTTPDate) -> Bool {
        lhs.secondsSinceEpoch < rhs.secondsSinceEpoch
    }

    /// The date as IMF-fixdate, such as `Fri, 15 May 2015 15:34:21 GMT`.
    public var description: String {
        String(decoding: imfFixdateBytes, as: UTF8.self)
    }

    /// The date as the 29 ASCII bytes of IMF-fixdate, for writing straight
    /// into a header without a `String`.
    public var imfFixdateBytes: [UInt8] {
        let wdays: [StaticString] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let mons: [StaticString] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let w = wdays[Int(wday) - 1].utf8Start
        let m = mons[Int(mon) - 1].utf8Start
        var buf = Array("   , 00     0000 00:00:00 GMT".utf8)
        let zero = UInt8(ascii: "0")
        buf[0] = w[0]
        buf[1] = w[1]
        buf[2] = w[2]
        buf[5] = zero + day / 10
        buf[6] = zero + day % 10
        buf[8] = m[0]
        buf[9] = m[1]
        buf[10] = m[2]
        buf[12] = zero + UInt8(year / 1000)
        buf[13] = zero + UInt8(year / 100 % 10)
        buf[14] = zero + UInt8(year / 10 % 10)
        buf[15] = zero + UInt8(year % 10)
        buf[17] = zero + hour / 10
        buf[18] = zero + hour % 10
        buf[20] = zero + min / 10
        buf[21] = zero + min % 10
        buf[23] = zero + sec / 10
        buf[24] = zero + sec % 10
        return buf
    }
}

func isLeapYear(_ y: UInt16) -> Bool {
    y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)
}
