# http

The HTTP namespace of rule.codes: its aliases over RFC 9110 and a whole HTTP exchange.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/http", branch: "main")`
- `.product(name: "HTTP", package: "http")`
- `.product(name: "HTTP Test", package: "http")`, which needs `traits: ["Test"]` on the `.package` line

## Products

- `HTTP` (library)
- `HTTP Test` (library)

## Traits

- `Test`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### HTTP

- `HTTP` (enum)
- `HTTP.Authentication` (typealias)
- `HTTP.Exchange` (struct)
- `HTTP.Exchange.Redaction` (struct)
- `HTTP.Field` (typealias)
- `HTTP.MediaType` (typealias)
- `HTTP.Message` (typealias)
- `HTTP.Method` (typealias)
- `HTTP.Negotiation` (typealias)
- `HTTP.Parameter` (typealias)
- `HTTP.Precondition` (typealias)
- `HTTP.Representation` (typealias)
- `HTTP.Status` (typealias)
- `HTTP.Target` (typealias)
- `HTTP.Token` (typealias)
- `HTTP.Version` (typealias)
- `IETF.RFC.9110.Message.Frame` (enum)
- `IETF.RFC.9110.Message.Frame.Error` (enum)
