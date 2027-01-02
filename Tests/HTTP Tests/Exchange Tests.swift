#if Exchange || Test
    import Byte
    import HTTP
    import HTTP_Exchange
    import IETF_RFC_9110
    import Standard_Library_Extensions_Test_Support
    import Testing

    #if Test
        import HTTP_Test
        import Snapshot
    #endif

    @Suite
    struct `Exchange Tests` {
        static func field(_ name: IETF.RFC.`9110`.Field.Name, _ value: String) -> IETF.RFC.`9110`.Field {
            IETF.RFC.`9110`.Field(name: name, value: IETF.RFC.`9110`.Field.Value(unchecked: value))
        }

        static func site(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            switch (request.method, request.target.reference ?? "") {
            case (.get, "/"):
                return IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [
                        field(.setCookie, "session=f81d4fae; Path=/; HttpOnly"),
                        field(.date, "Mon, 14 Dec 2026 09:00:00 GMT"),
                        field(.etag, "\"d2f1ce6b161b1867\""),
                        field(.contentType, "text/html; charset=utf-8"),
                    ],
                    content: [Byte](utf8: "<!doctype html><title>Home</title><h1>Home</h1>")
                )

            case (.post, "/subscribe"):
                return IETF.RFC.`9110`.Message.Response(
                    status: .seeOther,
                    headers: [field(.location, "/thanks"), field(.setCookie, "session=0c9a7b21; Path=/; HttpOnly")]
                )

            default:
                return IETF.RFC.`9110`.Message.Response(status: .notFound)
            }
        }

        static func request(
            _ method: IETF.RFC.`9110`.Method,
            _ target: String,
            headers: IETF.RFC.`9110`.Message.Headers = [],
            content: [Byte]? = nil
        ) -> IETF.RFC.`9110`.Message.Request<[Byte]> {
            IETF.RFC.`9110`.Message.Request(
                method: method,
                target: IETF.RFC.`9110`.Target(unchecked: target),
                headers: headers,
                content: content
            )
        }

        static func text(_ exchange: HTTP.Exchange, redacting redaction: HTTP.Exchange.Redaction = .init()) -> String {
            HTTP.Exchange(exchange, redacting: redaction).description
        }

        @Test(.hang)
        func `the text form is the request and then the response, in RFC 9112's form`() async {
            let exchange = await HTTP.Exchange(
                Self.request(
                    .post,
                    "/subscribe",
                    headers: [Self.field(.host, "example.com"), Self.field(.contentType, "application/x-www-form-urlencoded")],
                    content: [Byte](utf8: "email=ada%40example.com")
                ),
                answering: Self.site
            )

            #expect(
                Self.text(exchange) == """
                    POST /subscribe HTTP/1.1
                    Content-Length: 23
                    Content-Type: application/x-www-form-urlencoded
                    Host: example.com

                    email=ada%40example.com

                    HTTP/1.1 303 See Other
                    Location: /thanks
                    Set-Cookie: session=0c9a7b21; Path=/; HttpOnly
                    """
            )
        }

        @Test
        func `fields are written in one order, whatever order the site gave them in`() {
            let response = IETF.RFC.`9110`.Message.Response<[Byte]>(
                status: .ok,
                headers: [Self.field(.setCookie, "b=2"), Self.field(.contentType, "text/plain"), Self.field(.setCookie, "a=1")]
            )
            let turned = IETF.RFC.`9110`.Message.Response<[Byte]>(
                status: .ok,
                headers: [Self.field(.contentType, "text/plain"), Self.field(.setCookie, "b=2"), Self.field(.setCookie, "a=1")]
            )
            let request = Self.request(.get, "/")

            let first = Self.text(HTTP.Exchange(request: request, response: response))
            let second = Self.text(HTTP.Exchange(request: request, response: turned))

            #expect(first == second)
            #expect(first.hasSuffix("Content-Type: text/plain\nSet-Cookie: b=2\nSet-Cookie: a=1"))
        }

        @Test(.hang)
        func `a redaction replaces the values that change between runs and keeps the rest`() async {
            let exchange = await HTTP.Exchange(
                Self.request(.get, "/", headers: [Self.field(.cookie, "session=f81d4fae; theme=dark")]),
                answering: Self.site
            )

            let text = Self.text(exchange, redacting: HTTP.Exchange.Redaction(fields: [.date, .etag], cookies: ["session"]))

            #expect(text.contains("Cookie: session=<redacted>; theme=dark"))
            #expect(text.contains("Set-Cookie: session=<redacted>; Path=/; HttpOnly"))
            #expect(text.contains("Date: <redacted>"))
            #expect(text.contains("ETag: <redacted>"))
            #expect(!text.contains("f81d4fae"))
        }

        @Test
        func `a redaction keeps the attributes of a cookie that a strict reading would refuse`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/"),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [Self.field(.setCookie, "session=f81d4fae; Max-Age=soon; SameSite=Lax")]
                )
            )

            let text = Self.text(exchange, redacting: HTTP.Exchange.Redaction(cookies: ["session"]))

            #expect(text.contains("Set-Cookie: session=<redacted>; Max-Age=soon; SameSite=Lax"))
        }

        @Test
        func `a body that is not UTF-8 is written as its number of octets`() {
            let gzip: [Byte] = [Byte](bitPatterns: [0x1F, 0x8B, 0x08, 0x00, 0xFF, 0xFE, 0x00, 0x00])
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/"),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [Self.field(.contentEncoding, "gzip")],
                    content: gzip
                )
            )

            let text = Self.text(exchange)

            #expect(text.contains("Content-Encoding: gzip"))
            #expect(text.hasSuffix("(8 octets)"))
        }

        @Test
        func `the response follows a request whose body is not UTF-8`() {
            let content: [Byte] = [Byte](bitPatterns: [0xFF, 0x0D, 0x0A, 0x0D, 0x0A])
            let exchange = HTTP.Exchange(
                request: Self.request(.post, "/", content: content),
                response: IETF.RFC.`9110`.Message.Response(status: .ok, content: [Byte](utf8: "a\r\n\r\nb"))
            )

            #expect(
                Self.text(exchange)
                    == "POST / HTTP/1.1\nContent-Length: 5\n\n(5 octets)\n\nHTTP/1.1 200 OK\n\na\r\n\r\nb"
            )
        }

        @Test(.hang)
        func `a status without a reason phrase is written with the phrase RFC 9110 gives it`() async {
            let exchange = await HTTP.Exchange(Self.request(.get, "/missing"), answering: Self.site)

            #expect(Self.text(exchange).hasSuffix("HTTP/1.1 404 Not Found"))
        }

        @Test
        func `a chunked body is written with its chunks and trailers`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/"),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [Self.field(.transferEncoding, "chunked")],
                    content: [Byte](utf8: "Grüße, 🌍"),
                    trailers: [Self.field(.etag, "\"é\"")]
                )
            )

            #expect(
                Self.text(exchange)
                    == "GET / HTTP/1.1\n\nHTTP/1.1 200 OK\nTransfer-Encoding: chunked\n\n"
                    + "d\r\nGrüße, 🌍\r\n0\r\nETag: \"é\"\r\n\r\n"
            )
        }

        @Test
        func `a chunk that splits a scalar makes the body a number of octets`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/"),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [Self.field(.transferEncoding, "chunked")],
                    content: [Byte](utf8: String(repeating: "a", count: 8191) + "é")
                )
            )

            #expect(Self.text(exchange).hasSuffix("Transfer-Encoding: chunked\n\n(8211 octets)"))
        }

        @Test
        func `a message whose head cannot be written gives way to a line that says why`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/", headers: [Self.field(.contentLength, "ß")]),
                response: IETF.RFC.`9110`.Message.Response(status: .ok, headers: [Self.field(.contentLength, "x")])
            )

            let lines = Self.text(exchange).split(separator: "\n", omittingEmptySubsequences: false)

            #expect(lines.count == 3)
            #expect(lines.first?.hasPrefix("GET ") == true)
            #expect(lines.first?.hasSuffix(#": contentLength("ß")"#) == true)
            #expect(lines.last == #"200: contentLength("x")"#)
        }

        @Test
        func `a message that breaks off while it is written leaves only its error`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/", headers: [Self.field(.host, "a"), Self.field(.userAgent, "b\nc")]),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [Self.field(.etag, "a"), Self.field(.location, "b\nc")]
                )
            )

            let lines = Self.text(exchange).split(separator: "\n", omittingEmptySubsequences: false)

            #expect(lines.count == 3)
            #expect(lines.first?.hasPrefix("GET ") == true)
            #expect(lines.first?.contains("value") == true)
            #expect(lines.last?.hasPrefix("200: ") == true)
            #expect(lines.last?.contains("value") == true)
        }

        @Test
        func `a chunked message whose trailer cannot be written leaves only its error`() {
            let trailers: IETF.RFC.`9110`.Message.Trailers = [Self.field(.etag, "b\nc")]
            let exchange = HTTP.Exchange(
                request: IETF.RFC.`9110`.Message.Request(
                    method: .post,
                    target: IETF.RFC.`9110`.Target(unchecked: "/"),
                    headers: [Self.field(.transferEncoding, "chunked")],
                    content: [Byte](utf8: "a"),
                    trailers: trailers
                ),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [Self.field(.transferEncoding, "chunked")],
                    content: [Byte](utf8: "a"),
                    trailers: trailers
                )
            )

            let lines = Self.text(exchange).split(separator: "\n", omittingEmptySubsequences: false)

            #expect(lines.count == 3)
            #expect(lines.first?.hasPrefix("POST ") == true)
            #expect(lines.first?.hasSuffix(#": transferEncoding("chunked")"#) == true)
            #expect(lines.last == #"200: transferEncoding("chunked")"#)
        }

        @Test
        func `a target without a path is written as its error`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "?q"),
                response: IETF.RFC.`9110`.Message.Response(status: .noContent)
            )

            let lines = Self.text(exchange).split(separator: "\n", omittingEmptySubsequences: false)

            #expect(lines.first?.hasPrefix("GET ") == true)
            #expect(lines.first?.hasSuffix(": path") == true)
            #expect(lines.last == "HTTP/1.1 204 No Content")
        }

        @Test
        func `octets of a field that are not UTF-8 are written as the replacement character`() throws {
            let value = try IETF.RFC.`9110`.Field.Value([Byte](bitPatterns: [0x61, 0xFF, 0x62]))
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/"),
                response: IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [IETF.RFC.`9110`.Field(name: .etag, value: value)],
                    content: [Byte](utf8: "c")
                )
            )

            #expect(Self.text(exchange).hasSuffix("ETag: a\u{FFFD}b\n\nc"))
        }

        @Test
        func `a body that ends inside a scalar is written as its number of octets`() {
            let exchange = HTTP.Exchange(
                request: Self.request(.get, "/"),
                response: IETF.RFC.`9110`.Message.Response(status: .ok, content: [Byte](bitPatterns: [0x61, 0xC3]))
            )

            #expect(Self.text(exchange).hasSuffix("\n\n(2 octets)"))
        }

        @Test
        func `a Set-Cookie value that is no cookie is kept as it came`() {
            let redaction = HTTP.Exchange.Redaction(cookies: ["session"])
            let headers: IETF.RFC.`9110`.Message.Headers = [Self.field(.setCookie, "session")]

            #expect(redaction.redacted(headers) == headers)
        }

        #if Test
            @Test(.hang)
            func `the snapshot strategy captures the redacted text form`() async throws {
                let exchange = await HTTP.Exchange(
                    Self.request(.get, "/", headers: [Self.field(.host, "example.com"), Self.field(.cookie, "session=f81d4fae")]),
                    answering: Self.site
                )
                let redaction = HTTP.Exchange.Redaction(fields: [.date], cookies: ["session"])

                let captured = try await Snapshot.Strategy.exchange(redacting: redaction).capture(exchange)

                #expect(
                    captured == """
                        GET / HTTP/1.1
                        Cookie: session=<redacted>
                        Host: example.com

                        HTTP/1.1 200 OK
                        Content-Type: text/html; charset=utf-8
                        Date: <redacted>
                        ETag: "d2f1ce6b161b1867"
                        Set-Cookie: session=<redacted>; Path=/; HttpOnly

                        <!doctype html><title>Home</title><h1>Home</h1>
                        """
                )
            }
        #endif
    }
#endif
