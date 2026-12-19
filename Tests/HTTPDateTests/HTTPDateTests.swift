// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

import Testing

@testable import HTTPDate

/// Port of the `src/lib.rs` tests.
@Suite struct CrateTests {
    @Test func rfcExample() throws {
        let d: UInt64 = 784_111_777
        #expect(try parseHTTPDate("Sun, 06 Nov 1994 08:49:37 GMT") == d, "#1")
        #expect(try parseHTTPDate("Sunday, 06-Nov-94 08:49:37 GMT") == d, "#2")
        #expect(try parseHTTPDate("Sun Nov  6 08:49:37 1994") == d, "#3")
    }

    @Test func rfc850RequiresSpaceBeforeTime() {
        #expect((try? parseHTTPDate("Sunday, 06-Nov-94 08:49:37 GMT")) != nil)
        for separator in ["X", "\t", "0"] {
            let date = "Sunday, 06-Nov-94\(separator)08:49:37 GMT"
            #expect(throws: HTTPDateError.invalidDate, "accepted \(date.debugDescription)") {
                try parseHTTPDate(date)
            }
        }
    }

    @Test func test2() throws {
        #expect(try parseHTTPDate("Sun, 02 Oct 2016 14:44:11 GMT") == 1_475_419_451, "#1")
        #expect(throws: HTTPDateError.self) { try parseHTTPDate("Sun Nov 10 08:00:00 1000") }
        #expect(throws: HTTPDateError.self) { try parseHTTPDate("Sun Nov 10 08*00:00 2000") }
        #expect(throws: HTTPDateError.self) { try parseHTTPDate("Sunday, 06-Nov-94 08+49:37 GMT") }
    }

    @Test func test3() throws {
        var d: UInt64 = 0
        #expect(try parseHTTPDate("Thu, 01 Jan 1970 00:00:00 GMT") == d)
        let steps: [(UInt64, String)] = [
            (3600, "Thu, 01 Jan 1970 01:00:00 GMT"),
            (86400, "Fri, 02 Jan 1970 01:00:00 GMT"),
            (2_592_000, "Sun, 01 Feb 1970 01:00:00 GMT"),
            (2_592_000, "Tue, 03 Mar 1970 01:00:00 GMT"),
            (31_536_005, "Wed, 03 Mar 1971 01:00:05 GMT"),
            (15_552_000, "Mon, 30 Aug 1971 01:00:05 GMT"),
            (6_048_000, "Mon, 08 Nov 1971 01:00:05 GMT"),
            (864_000_000, "Fri, 26 Mar 1999 01:00:05 GMT"),
        ]
        for (delta, text) in steps {
            d += delta
            #expect(try parseHTTPDate(text) == d, "\(text)")
        }
    }

    @Test func fmt() throws {
        #expect(try formatHTTPDate(0) == "Thu, 01 Jan 1970 00:00:00 GMT")
        #expect(try formatHTTPDate(1_475_419_451) == "Sun, 02 Oct 2016 14:44:11 GMT")
    }

    @Test func sizeOf() {
        #expect(MemoryLayout<HTTPDate>.size == 8)
    }

    @Test func dateComparison() throws {
        let a: UInt64 = 784_111_777
        let b = a + 30
        #expect(a < b)
        let aDate = try HTTPDate(secondsSinceEpoch: a)
        let bDate = try HTTPDate(secondsSinceEpoch: b)
        #expect(aDate < bDate)
        #expect(!(bDate < aDate))
    }

    @Test func parseBadDate() {
        // 1994-11-07 is actually a Monday
        #expect(throws: HTTPDateError.invalidDate) { try HTTPDate("Sun, 07 Nov 1994 08:48:37 GMT") }
    }
}

/// Tests added in this port.
@Suite struct PortTests {
    @Test func roundTripEveryDayOverFourCenturies() throws {
        // Every day from 1970 to 2400 at a fixed time of day, plus 9999-12-31.
        var seconds: UInt64 = 45_296  // 12:34:56
        while seconds < 13_574_563_200 {
            let date = try HTTPDate(secondsSinceEpoch: seconds)
            #expect(date.secondsSinceEpoch == seconds)
            #expect(try HTTPDate(date.description) == date)
            seconds += 86400
        }
        let last = try HTTPDate(secondsSinceEpoch: HTTPDate.limit - 1)
        #expect(last.description == "Fri, 31 Dec 9999 23:59:59 GMT")
        #expect(try HTTPDate(last.description) == last)
    }

    @Test func leapDays() throws {
        #expect(try parseHTTPDate("Tue, 29 Feb 2000 00:00:00 GMT") == 951_782_400)
        #expect(try parseHTTPDate("Thu, 29 Feb 2024 00:00:00 GMT") == 1_709_164_800)
        #expect(throws: HTTPDateError.invalidDate) { try HTTPDate("Thu, 29 Feb 2100 00:00:00 GMT") }
        #expect(throws: HTTPDateError.invalidDate) { try HTTPDate("Thu, 31 Apr 2024 00:00:00 GMT") }
    }

    @Test func outOfRange() {
        #expect(throws: HTTPDateError.outOfRange) { try HTTPDate(secondsSinceEpoch: HTTPDate.limit) }
        #expect(throws: HTTPDateError.outOfRange) { try HTTPDate(secondsSinceEpoch: Int64(-1)) }
        #expect(throws: HTTPDateError.outOfRange) { try formatHTTPDate(UInt64.max) }
    }

    @Test func rfc850TwoDigitYears() throws {
        #expect(try HTTPDate("Thursday, 01-Jan-70 00:00:00 GMT").secondsSinceEpoch == 0)
        #expect(try HTTPDate("Tuesday, 31-Dec-69 00:00:00 GMT").description == "Tue, 31 Dec 2069 00:00:00 GMT")
    }

    @Test func surroundingWhitespaceIsTrimmed() throws {
        #expect(try parseHTTPDate(" \t Sun, 06 Nov 1994 08:49:37 GMT\r\n") == 784_111_777)
    }

    @Test func malformedInputs() {
        for input in [
            "", "Sun, 06 Nov 1994 08:49:37 UTC", "sun, 06 Nov 1994 08:49:37 GMT", "Sun, 06 nov 1994 08:49:37 GMT",
            "Sun, 6 Nov 1994 08:49:37 GMT", "Sun, 06 Nov 1994 24:00:00 GMT", "Sun, 06 Nov 1994 08:60:00 GMT",
            "Sun, 06 Nov 1994 08:49:60 GMT", "Sun, 00 Nov 1994 08:49:37 GMT", "Thu, 01 Jan 1969 00:00:00 GMT",
            "Sun, 06 Nov 1994 08:49:37 GMTx", "Sunday, 06-Nov-1994 08:49:37 GMT",
            "Sun Nov 06 08:49:37 1994 GMT", "Sun Nov  6 08:49:37 94", "Sunday,", "Wednesday, ",
            "Sün, 06 Nov 1994 08:49:37 GMT",
        ] {
            #expect(throws: HTTPDateError.invalidDate, "\(input.debugDescription)") { try HTTPDate(input) }
        }
    }

    @Test func asctimeTwoDigitDay() throws {
        #expect(try HTTPDate("Wed Nov 16 08:49:37 1994").description == "Wed, 16 Nov 1994 08:49:37 GMT")
    }

    @Test func bytesAndImfFixdateBytes() throws {
        let date = try HTTPDate(bytes: Array("Sun, 06 Nov 1994 08:49:37 GMT".utf8))
        #expect(date.imfFixdateBytes == Array("Sun, 06 Nov 1994 08:49:37 GMT".utf8))
        #expect(throws: HTTPDateError.invalidDate) { try HTTPDate(bytes: [0xFF]) }
    }

    @Test func hashableAndEquatable() throws {
        let a = try HTTPDate("Sun, 06 Nov 1994 08:49:37 GMT")
        let b = try HTTPDate("Sunday, 06-Nov-94 08:49:37 GMT")
        #expect(a == b)
        #expect(Set([a, b]).count == 1)
    }

    @Test func nowIsAfter2026() {
        #expect(HTTPDate.now().secondsSinceEpoch > 1_766_000_000)
    }
}
