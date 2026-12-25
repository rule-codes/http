#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import HTTP
    import IETF_RFC_9110
    import Testing

    extension Allocations {
        static let request = IETF.RFC.`9110`.Message.Request<[Byte]>(
            method: .get,
            target: IETF.RFC.`9110`.Target(unchecked: "/a"),
            headers: [IETF.RFC.`9110`.Field(name: .accept, value: .init(unchecked: "text/html"))]
        )

        @Test
        func `framing a request`() {
            Self.record("HTTP.Message.Frame.request(_:)", expected: 1) {
                Benchmark.consume(HTTP.Message.Frame.request(Self.request))
            }
        }
    }
#endif
