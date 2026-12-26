#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import HTTP
    import HTTP_Exchange
    import HTTP_Test
    import Snapshot
    import Testing

    extension Allocations {

        @Test
        func `A strategy that redacts holds its redaction in one closure`() {
            let redaction = HTTP.Exchange.Redaction.changing
            Self.record("Snapshot.Strategy.exchange(redacting:)", expected: 1) {
                Benchmark.consume(Snapshot.Strategy<HTTP.Exchange, Swift.String>.exchange(redacting: redaction))
            }
        }
    }
#endif
