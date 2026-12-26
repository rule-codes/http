#if Test
    public import HTTP
    public import HTTP_Exchange
    public import Snapshot

    extension Snapshot.Strategy where Input == HTTP.Exchange, Output == Swift.String {
        public static func exchange(redacting redaction: HTTP.Exchange.Redaction = .init()) -> Self {
            Self(suffix: "txt", representation: .text, comparison: .lines) { (exchange: HTTP.Exchange) async -> Swift.String in
                HTTP.Exchange(exchange, redacting: redaction).description
            }
        }
    }
#endif
