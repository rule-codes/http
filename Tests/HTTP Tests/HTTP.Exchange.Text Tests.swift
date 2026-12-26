#if Exchange || Test
    import Byte
    import Testing

    import HTTP

    @testable import HTTP_Exchange

    @Suite
    struct `HTTP.Exchange.Text Tests` {
        @Test
        func `the buffer an exchange is written into holds its bytes and replaces a range of them`() {
            var text = HTTP.Exchange.Text()
            text.append(contentsOf: [Byte](utf8: "abcd"))
            let second = text.index(after: text.startIndex)

            text.replaceSubrange(second..<text.index(after: second), with: [Byte](utf8: "XY"))

            #expect([Byte](text) == [Byte](utf8: "aXYcd"))
            #expect(text.string == "aXYcd")
        }
    }
#endif
