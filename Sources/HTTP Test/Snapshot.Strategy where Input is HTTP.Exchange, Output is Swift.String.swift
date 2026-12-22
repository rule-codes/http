#if Test
    public import HTTP
    public import Snapshot

    extension Snapshot.Strategy where Input == HTTP.Exchange, Output == Swift.String {
        public static var exchange: Self {
            Self(suffix: "txt", representation: .text, comparison: .lines) { (exchange: HTTP.Exchange) async -> Swift.String in
                exchange.description
            }
        }

        public static func exchange(redacting redaction: HTTP.Exchange.Redaction) -> Self {
            Self(suffix: "txt", representation: .text, comparison: .lines) { (exchange: HTTP.Exchange) async -> Swift.String in
                HTTP.Exchange(exchange, redacting: redaction).description
            }
        }
    }
#endif
