// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// The single error type thrown by `HTTPDate`.
///
/// The crate has one opaque parse error and panics on out-of-range times.
/// This port throws for both. The enum is not frozen.
public enum HTTPDateError: Error, Sendable, Hashable, CustomStringConvertible {
    /// The text is not an IMF-fixdate, RFC 850 or asctime date, or names a
    /// day that does not exist (such as the wrong weekday).
    case invalidDate
    /// The time is not between 1970-01-01 and 9999-12-31, which is all an
    /// HTTP date can hold.
    case outOfRange

    public var description: String {
        switch self {
        case .invalidDate: "string contains no or an invalid date"
        case .outOfRange: "date must be between 1970 and 9999"
        }
    }
}
