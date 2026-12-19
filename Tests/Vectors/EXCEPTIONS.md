# Test-parity exceptions

Per [RFC-0002](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0002-test-parity-policy.md), this file records how the tests differ from upstream.

## Source: `httpdate` 1.0.4 (pyfisch/httpdate)

Ported: every test in `src/lib.rs`, in `CrateTests`.

Not ported:
- **`testcase`.** A fuzzing helper marked `dead_code`; no test calls it. `PortTests.roundTripEveryDayOverFourCenturies` and `malformedInputs` cover the same ground.
- **`benches/benchmarks.rs`.** Criterion benchmarks, not tests.

Other differences:
- **`SystemTime`** is replaced by Unix seconds (`UInt64`). `UNIX_EPOCH + Duration::from_secs(n)` in the crate's tests is `n` here.
- **`test_date_comparison`** compares `UInt64` seconds and `HTTPDate` values; `Ord::cmp` is Swift's `<`.
- **`size_of`** checks `MemoryLayout<HTTPDate>.size == 8`. The stored fields put `year` first to get there.
- **Out of range.** The crate panics for times before 1970 or after 9999 (`From<SystemTime>`). Here `init(secondsSinceEpoch:)` and `formatHTTPDate(_:)` throw `HTTPDateError.outOfRange`.
- **Error type.** The crate's opaque `Error` is `HTTPDateError.invalidDate`, with the same message.

## Added tests

`PortTests`: a round trip of every day from 1970 to 2400 plus 9999-12-31, leap days, out-of-range times, RFC 850 two-digit years at both ends of the window, whitespace trimming, malformed inputs, two-digit asctime days, byte input and output, hashing, and `now()`.
