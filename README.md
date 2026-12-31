# http

The HTTP namespace of rule.codes: its aliases over RFC 9110 and a whole HTTP exchange.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/http", branch: "main")`
- `.product(name: "HTTP", package: "http")`
- `.product(name: "HTTP Exchange", package: "http")`, which needs `traits: ["Exchange"]` on the `.package` line
- `.product(name: "HTTP Place", package: "http")`, which needs `traits: ["Place"]` on the `.package` line
- `.product(name: "HTTP Test", package: "http")`, which needs `traits: ["Test"]` on the `.package` line

Module `HTTP` here has the same name as the one of Zewo/zewo, and no alias is known to build both into one app.

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `HTTP` (library)
- `HTTP Exchange` (library)
- `HTTP Place` (library)
- `HTTP Test` (library)

## Traits

- `Exchange`
- `Place`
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

### HTTP_Exchange

- `HTTP.Exchange` (struct)
- `HTTP.Exchange.Redaction` (struct)

### HTTP_Place

- `HTTP.Place` (enum)
