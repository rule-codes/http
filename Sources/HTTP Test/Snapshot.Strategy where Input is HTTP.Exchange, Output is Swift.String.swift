#if Test
    public import HTTP
    public import Snapshot

    extension Snapshot.Strategy where Input == HTTP.Exchange, Output == Swift.String {
        public static var exchange: Self {
            exchange(redacting: HTTP.Exchange.Redaction())
        }

        public static func exchange(redacting redaction: HTTP.Exchange.Redaction) -> Self {
            Snapshot.Strategy<Swift.String, Swift.String>.lines.pullback { exchange in
                HTTP.Exchange(exchange, redacting: redaction).description
            }
        }
    }
#endif
