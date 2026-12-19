# ``HTTPDate``

HTTP date parsing and formatting, translated from the Rust `httpdate` crate.

## Overview

HTTP headers such as `Date`, `Last-Modified` and `If-Modified-Since` carry timestamps in UTC
with whole seconds. ``HTTPDate`` parses the three forms RFC 9110 §5.6.7 allows and formats the
preferred one, IMF-fixdate.

```swift
import HTTPDate

let date = try HTTPDate("Sun, 06 Nov 1994 08:49:37 GMT")
date.secondsSinceEpoch   // 784111777
HTTPDate.now().description
```

## Topics

### Dates

- ``HTTPDate``

### Functions

- ``parseHTTPDate(_:)``
- ``formatHTTPDate(_:)``

### Errors

- ``HTTPDateError``
