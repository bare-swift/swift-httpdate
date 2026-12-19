# Changelog

All notable changes to this package are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-19

### Added

- `HTTPDate`: parses IMF-fixdate, RFC 850 and asctime dates, formats IMF-fixdate, converts to and from Unix seconds, and compares by instant. It is 8 bytes.
- `parseHTTPDate(_:)` and `formatHTTPDate(_:)`, the crate's two functions, on Unix seconds.
- `HTTPDate.now()`, from the system's real-time clock.
- `HTTPDate(bytes:)` and `imfFixdateBytes`, for header values as bytes.
- `HTTPDateError`, a non-frozen error enum.
