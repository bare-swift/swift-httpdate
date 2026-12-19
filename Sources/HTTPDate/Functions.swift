// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// Parses a date from an HTTP header field into Unix time.
/// The crate's `parse_http_date`.
///
/// - Throws: ``HTTPDateError/invalidDate``.
public func parseHTTPDate(_ string: String) throws(HTTPDateError) -> UInt64 {
    try HTTPDate(string).secondsSinceEpoch
}

/// Formats a Unix time as IMF-fixdate, such as `Fri, 15 May 2015 15:34:21 GMT`.
/// The crate's `fmt_http_date`.
///
/// - Throws: ``HTTPDateError/outOfRange`` for a time in the year 10000 or later.
public func formatHTTPDate(_ secondsSinceEpoch: UInt64) throws(HTTPDateError) -> String {
    try HTTPDate(secondsSinceEpoch: secondsSinceEpoch).description
}

extension HTTPDate {
    /// The current time from the system's real-time clock, truncated to the second.
    ///
    /// Use it for a response's `Date` header. It traps only if the system
    /// clock is set before 1970 or after 9999.
    public static func now() -> HTTPDate {
        var ts = timespec()
        _ = clock_gettime(CLOCK_REALTIME, &ts)
        return try! HTTPDate(secondsSinceEpoch: Int64(ts.tv_sec))
    }
}
