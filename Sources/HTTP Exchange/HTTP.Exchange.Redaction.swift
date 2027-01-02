#if Exchange || Test
    public import HTTP
    import IETF_RFC_10025
    public import IETF_RFC_9110

    extension HTTP.Exchange {
        public struct Redaction: Sendable {
            public let fields: [IETF.RFC.`9110`.Field.Name]

            public let cookies: [String]

            public init(fields: [IETF.RFC.`9110`.Field.Name] = [], cookies: [String] = []) {
                self.fields = fields
                self.cookies = cookies
            }
        }
    }

    extension HTTP.Exchange.Redaction {
        public static let placeholder = "<redacted>"

        public static let changing = Self(fields: [.date, .etag, .lastModified])

        public func redacted(_ headers: IETF.RFC.`9110`.Message.Headers) -> IETF.RFC.`9110`.Message.Headers {
            IETF.RFC.`9110`.Message.Headers(headers.map(redacted))
        }

        func redacted(_ field: IETF.RFC.`9110`.Field) -> IETF.RFC.`9110`.Field {
            if fields.contains(field.name) {
                return IETF.RFC.`9110`.Field(name: field.name, value: IETF.RFC.`9110`.Field.Value(unchecked: Self.placeholder))
            }
            guard !cookies.isEmpty else { return field }
            if field.name == .cookie {
                var cookie = IETF.RFC.`10025`.Cookie.parse(skippingInvalidPairs: field.value.text)
                cookie.pairs = cookie.pairs.map(redacted)
                return IETF.RFC.`9110`.Field(name: field.name, value: IETF.RFC.`9110`.Field.Value(unchecked: cookie.headerValue))
            }
            if field.name == .setCookie {
                do throws(IETF.RFC.`10025`.Set.Cookie.Received.Error) {
                    let received = try IETF.RFC.`10025`.Set.Cookie.Received(field.value.text)
                    guard cookies.contains(received.name) else { return field }
                    let attributes = field.value.text.drop { $0 != ";" }
                    let value = IETF.RFC.`9110`.Field.Value(unchecked: "\(received.name)=\(Self.placeholder)\(attributes)")
                    return IETF.RFC.`9110`.Field(name: field.name, value: value)
                } catch {
                    return field
                }
            }
            return field
        }

        func redacted(_ pair: IETF.RFC.`10025`.Cookie.Pair) -> IETF.RFC.`10025`.Cookie.Pair {
            guard cookies.contains(pair.name) else { return pair }
            do throws(IETF.RFC.`10025`.Cookie.Pair.Error) {
                return try IETF.RFC.`10025`.Cookie.Pair(name: pair.name, value: Self.placeholder)
            } catch {
                return pair
            }
        }
    }

    extension HTTP.Exchange.Redaction: Swift.Hashable {}
#endif
