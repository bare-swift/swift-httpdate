# swift-httpdate

HTTP date parsing and formatting for Swift. It's translated from the Rust [`httpdate`](https://crates.io/crates/httpdate) crate (1.0.4). It's Sendable and Foundation-free.

Part of the [bare-swift](https://github.com/bare-swift) ecosystem. Headers such as `Date`, `Last-Modified`, `Expires`, `If-Modified-Since` and `Retry-After` carry these dates.

## Install

```swift
.package(url: "https://github.com/bare-swift/swift-httpdate.git", from: "0.1.0")
```

```swift
.product(name: "HTTPDate", package: "swift-httpdate")
```

## Usage

```swift
import HTTPDate

let date = try HTTPDate("Sun, 06 Nov 1994 08:49:37 GMT")
date.secondsSinceEpoch                  // 784111777
date.description                        // "Sun, 06 Nov 1994 08:49:37 GMT"

// The legacy forms parse too, and always format as IMF-fixdate.
try HTTPDate("Sunday, 06-Nov-94 08:49:37 GMT") == date   // true
try HTTPDate("Sun Nov  6 08:49:37 1994") == date         // true

try parseHTTPDate("Thu, 01 Jan 1970 00:00:00 GMT")       // 0
try formatHTTPDate(1_475_419_451)                         // "Sun, 02 Oct 2016 14:44:11 GMT"

HTTPDate.now().description              // for a response's Date header
```

- **Formats.** Parsing accepts IMF-fixdate, RFC 850 and asctime (RFC 9110 §5.6.7), with surrounding whitespace. Two-digit RFC 850 years map to 1970–2069. The weekday must match the date.
- **Range.** An `HTTPDate` holds whole seconds from 1970-01-01 to 9999-12-31 UTC. Times outside that range throw `HTTPDateError.outOfRange`, where the crate panics.
- **Time type.** The crate converts to and from `SystemTime`. This port uses Unix seconds (`UInt64`, or `Int64` to reject negatives) and has no dependency.
- **Bytes.** `HTTPDate(bytes:)` parses a header value's raw bytes, and `imfFixdateBytes` gives the 29 bytes to write.

## License

Apache 2.0 with LLVM exception. See [NOTICE](NOTICE) for the upstream crate's license.
