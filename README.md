# http

Use this package to name HTTP once. `HTTP` is the namespace of the fleet's HTTP packages: its RFC 9110 names are typealiases into `IETF.RFC.`9110``, so extending `HTTP.Target` extends the RFC 9110 type. `HTTP.Exchange` is one request and the response to it, with a text form for a reader and a redaction for values that change between runs. The tests are the examples.

## Laws

- `HTTP.Method`, `HTTP.Status`, `HTTP.Field`, `HTTP.Message` and the other RFC 9110 names are the types of ietf-rfc-9110, not copies of them.
- `HTTP.Exchange(request, answering: site)` sends a request to a function and keeps the request with its response.
- An exchange's `description` is the request and then the response, each in RFC 9112's form, with a blank line between them. Header fields are written in one order, by name and then by the order the site gave them, so two runs give one text. A request with content and no framing field gets a `Content-Length`. A status without a reason phrase is written with the phrase RFC 9110 gives it. A body that is not UTF-8 is written as its number of octets.
- `HTTP.Exchange(exchange, redacting: redaction)` replaces the value of each named field, and of each named cookie in `Cookie` and `Set-Cookie`, with `<redacted>`, and keeps the rest. `HTTP.Exchange.Redaction.changing` names `Date`, `ETag` and `Last-Modified`.
- With the `Test` trait, `HTTP Test` gives the snapshot strategy `Test.Snapshot.Strategy.exchange` and `.exchange(redacting:)` of the package test: the redacted text form, compared line by line.
