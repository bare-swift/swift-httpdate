// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

extension HTTPDate {
    /// Parses a date from an HTTP header field.
    ///
    /// Accepts IMF-fixdate (`Sun, 06 Nov 1994 08:49:37 GMT`), RFC 850
    /// (`Sunday, 06-Nov-94 08:49:37 GMT`) and asctime
    /// (`Sun Nov  6 08:49:37 1994`), with surrounding whitespace. Two-digit
    /// RFC 850 years map to 1970–2069. The weekday must match the date.
    ///
    /// - Throws: ``HTTPDateError/invalidDate``.
    public init(_ string: String) throws(HTTPDateError) {
        try self.init(bytes: Array(string.utf8))
    }

    /// Parses a date from the raw bytes of a header value.
    ///
    /// - Throws: ``HTTPDateError/invalidDate``, also for any byte outside ASCII.
    public init(bytes: some Collection<UInt8>) throws(HTTPDateError) {
        guard bytes.allSatisfy({ $0 < 0x80 }) else { throw .invalidDate }
        let s = trimASCIIWhitespace(Array(bytes))
        guard let date = parseIMFFixdate(s) ?? parseRFC850Date(s) ?? parseAsctime(s), date.isValid else {
            throw .invalidDate
        }
        self = date
    }
}

/// Rust's `str::trim` on ASCII text: tab, line feed, vertical tab, form feed,
/// carriage return and space.
func trimASCIIWhitespace(_ s: [UInt8]) -> ArraySlice<UInt8> {
    func isSpace(_ b: UInt8) -> Bool { b == 0x20 || (0x09...0x0D).contains(b) }
    var lo = s.startIndex
    var hi = s.endIndex
    while lo < hi && isSpace(s[lo]) { lo += 1 }
    while hi > lo && isSpace(s[hi - 1]) { hi -= 1 }
    return s[lo..<hi]
}

private func digit(_ b: UInt8) -> UInt8? {
    let d = b &- UInt8(ascii: "0")
    return d < 10 ? d : nil
}

private func int2(_ s: ArraySlice<UInt8>, _ at: Int) -> UInt8? {
    let i = s.startIndex + at
    guard let high = digit(s[i]), let low = digit(s[i + 1]) else { return nil }
    return high * 10 + low
}

private func int4(_ s: ArraySlice<UInt8>, _ at: Int) -> UInt16? {
    let i = s.startIndex + at
    guard let a = digit(s[i]), let b = digit(s[i + 1]), let c = digit(s[i + 2]), let d = digit(s[i + 3]) else {
        return nil
    }
    return UInt16(a) * 1000 + UInt16(b) * 100 + UInt16(c) * 10 + UInt16(d)
}

private func byte(_ s: ArraySlice<UInt8>, _ at: Int) -> UInt8 { s[s.startIndex + at] }

private func matches(_ s: ArraySlice<UInt8>, _ at: Int, _ text: StaticString) -> Bool {
    let start = s.startIndex + at
    guard s.endIndex - start >= text.utf8CodeUnitCount else { return false }
    return text.withUTF8Buffer { s[start..<start + $0.count].elementsEqual($0) }
}

/// Finds which of `names` appears at `at`, as a 1-based index.
private func lookup(_ s: ArraySlice<UInt8>, _ at: Int, _ names: [StaticString]) -> UInt8? {
    for (i, name) in names.enumerated() where matches(s, at, name) { return UInt8(i + 1) }
    return nil
}

private let imfMonths: [StaticString] = [
    " Jan ", " Feb ", " Mar ", " Apr ", " May ", " Jun ", " Jul ", " Aug ", " Sep ", " Oct ", " Nov ", " Dec ",
]
private let imfWdays: [StaticString] = ["Mon, ", "Tue, ", "Wed, ", "Thu, ", "Fri, ", "Sat, ", "Sun, "]
private let rfc850Months: [StaticString] = [
    "-Jan-", "-Feb-", "-Mar-", "-Apr-", "-May-", "-Jun-", "-Jul-", "-Aug-", "-Sep-", "-Oct-", "-Nov-", "-Dec-",
]
private let rfc850Wdays: [StaticString] = [
    "Monday, ", "Tuesday, ", "Wednesday, ", "Thursday, ", "Friday, ", "Saturday, ", "Sunday, ",
]
private let ascMonths: [StaticString] = [
    "Jan ", "Feb ", "Mar ", "Apr ", "May ", "Jun ", "Jul ", "Aug ", "Sep ", "Oct ", "Nov ", "Dec ",
]
private let ascWdays: [StaticString] = ["Mon ", "Tue ", "Wed ", "Thu ", "Fri ", "Sat ", "Sun "]

/// `Sun, 06 Nov 1994 08:49:37 GMT`
func parseIMFFixdate(_ s: ArraySlice<UInt8>) -> HTTPDate? {
    guard s.count == 29, matches(s, 25, " GMT"), byte(s, 16) == UInt8(ascii: " "),
        byte(s, 19) == UInt8(ascii: ":"), byte(s, 22) == UInt8(ascii: ":")
    else { return nil }
    guard let sec = int2(s, 23), let min = int2(s, 20), let hour = int2(s, 17), let day = int2(s, 5),
        let mon = lookup(s, 7, imfMonths), let year = int4(s, 12), let wday = lookup(s, 0, imfWdays)
    else { return nil }
    return HTTPDate(sec: sec, min: min, hour: hour, day: day, mon: mon, year: year, wday: wday)
}

/// `Sunday, 06-Nov-94 08:49:37 GMT`
func parseRFC850Date(_ full: ArraySlice<UInt8>) -> HTTPDate? {
    guard full.count >= 23 else { return nil }
    var wday: UInt8?
    var s = full
    for (i, name) in rfc850Wdays.enumerated() where matches(full, 0, name) {
        wday = UInt8(i + 1)
        s = full.dropFirst(name.utf8CodeUnitCount)
        break
    }
    guard let wday else { return nil }
    guard s.count == 22, byte(s, 9) == UInt8(ascii: " "), byte(s, 12) == UInt8(ascii: ":"),
        byte(s, 15) == UInt8(ascii: ":"), matches(s, 18, " GMT")
    else { return nil }
    guard var year = int2(s, 7).map(UInt16.init) else { return nil }
    year += year < 70 ? 2000 : 1900
    guard let sec = int2(s, 16), let min = int2(s, 13), let hour = int2(s, 10), let day = int2(s, 0),
        let mon = lookup(s, 2, rfc850Months)
    else { return nil }
    return HTTPDate(sec: sec, min: min, hour: hour, day: day, mon: mon, year: year, wday: wday)
}

/// `Sun Nov  6 08:49:37 1994`
func parseAsctime(_ s: ArraySlice<UInt8>) -> HTTPDate? {
    guard s.count == 24, byte(s, 10) == UInt8(ascii: " "), byte(s, 13) == UInt8(ascii: ":"),
        byte(s, 16) == UInt8(ascii: ":"), byte(s, 19) == UInt8(ascii: " ")
    else { return nil }
    let day: UInt8?
    if byte(s, 8) == UInt8(ascii: " ") {
        day = digit(byte(s, 9))
    } else {
        day = int2(s, 8)
    }
    guard let day, let sec = int2(s, 17), let min = int2(s, 14), let hour = int2(s, 11),
        let mon = lookup(s, 4, ascMonths), let year = int4(s, 20), let wday = lookup(s, 0, ascWdays)
    else { return nil }
    return HTTPDate(sec: sec, min: min, hour: hour, day: day, mon: mon, year: year, wday: wday)
}
