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

        @Test
        func `a return that ends no line is kept in its place`() {
            var text = HTTP.Exchange.Text()
            text.append(contentsOf: [0x61, 0xC3, 0x0D, 0x62, 0x0D, 0x0A, 0x63, 0x0D].map { Byte(bitPattern: $0) })
            text.close()

            #expect(text.string == "a\u{FFFD}\rb\nc\r")
        }

        @Test
        func `an index at the end of the text holds no byte`() async {
            await #expect(processExitsWith: .failure) {
                var text = HTTP.Exchange.Text()
                text.append(contentsOf: [Byte](utf8: "a"))
                print(text[text.endIndex])
            }
        }

        @Test
        func `a range past the end of the text cannot be replaced`() async {
            await #expect(processExitsWith: .failure) {
                var longer = HTTP.Exchange.Text()
                longer.append(contentsOf: [Byte](utf8: "abc"))
                var text = HTTP.Exchange.Text()
                text.append(contentsOf: [Byte](utf8: "a"))
                text.replaceSubrange(longer.endIndex..<longer.endIndex, with: [Byte](utf8: "b"))
                print(text.string)
            }
        }
    }
#endif
