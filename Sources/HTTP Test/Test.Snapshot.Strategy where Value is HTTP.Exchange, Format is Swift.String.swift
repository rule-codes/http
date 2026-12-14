#if Test
    public import HTTP
    public import Test

    extension Test::Test.Snapshot.Strategy where Value == HTTP.Exchange, Format == Swift.String {
        public static var exchange: Self {
            exchange(redacting: HTTP.Exchange.Redaction())
        }

        public static func exchange(redacting redaction: HTTP.Exchange.Redaction) -> Self {
            Test::Test.Snapshot.Strategy<Swift.String, Swift.String>.lines.pullback { exchange in
                HTTP.Exchange(exchange, redacting: redaction).description
            }
        }
    }
#endif
