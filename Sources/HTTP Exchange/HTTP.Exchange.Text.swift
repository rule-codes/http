#if Exchange || Test
    import Byte
    import HTTP

    extension HTTP.Exchange {
        struct Text {
            var string = ""

            private var start = 0
            private var body: Int?
            private var octets = 0
            private var isText = true
            private var last: UInt32 = 0
            private var isReturnHeld = false
            private var pending: UInt32 = 0
            private var length = 0

            init() {}
        }
    }

    extension HTTP.Exchange.Text {
        init(capacity: Int) {
            string.reserveCapacity(capacity)
        }

        mutating func open() {
            start = string.utf8.count
            body = nil
            octets = 0
            isText = true
            last = 0
            isReturnHeld = false
            pending = 0
            length = 0
        }

        mutating func close() {
            flush()
            if isReturnHeld { string.append("\r") }
            guard let body else { return }
            guard octets > 0 else {
                truncate(to: string.utf8.count - 2)
                return
            }
            guard !isText else { return }
            truncate(to: body)
            string += "(\(octets) octets)"
        }

        mutating func discard() {
            truncate(to: start)
        }

        private mutating func truncate(to offset: Int) {
            let index = string.utf8.index(string.utf8.startIndex, offsetBy: offset)
            string.removeSubrange(index...)
        }

        private mutating func take(_ unit: UInt8) {
            guard body == nil else {
                octets += 1
                if isText { decode(unit) }
                return
            }
            last = last << 8 | UInt32(unit)
            if isReturnHeld, unit != 0x0A { string.append("\r") }
            isReturnHeld = unit == 0x0D
            if isReturnHeld {
                flush()
                return
            }
            decode(unit)
            if last == 0x0D0A_0D0A {
                body = string.utf8.count
                isText = true
            }
        }

        private mutating func decode(_ unit: UInt8) {
            if unit & 0xC0 != 0x80 || length == 4 { flush() }
            guard unit >= 0x80 else {
                string.append(Character(Unicode.Scalar(unit)))
                return
            }
            pending |= UInt32(unit) << (8 * length)
            length += 1
        }

        private mutating func flush() {
            guard length > 0 else { return }
            var units = (0..<length).lazy.map { [pending] in UInt8(truncatingIfNeeded: pending >> (8 * $0)) }.makeIterator()
            var decoder = UTF8()
            while true {
                switch decoder.decode(&units) {
                case .scalarValue(let scalar):
                    string.append(Character(scalar))

                case .error:
                    isText = false
                    string.append("\u{FFFD}")

                case .emptyInput:
                    pending = 0
                    length = 0
                    return
                }
            }
        }
    }

    extension HTTP.Exchange.Text: RangeReplaceableCollection {
        var startIndex: String.Index { string.utf8.startIndex }

        var endIndex: String.Index { string.utf8.endIndex }

        subscript(position: String.Index) -> Byte { Byte(bitPattern: string.utf8[position]) }

        func index(after index: String.Index) -> String.Index { string.utf8.index(after: index) }

        mutating func append(_ byte: Byte) {
            take(byte.bitPattern)
        }

        mutating func append<Bytes: Swift.Sequence<Byte>>(contentsOf bytes: Bytes) {
            if let array = bytes as? [Byte] {
                for byte in array { take(byte.bitPattern) }
            } else if let slice = bytes as? ArraySlice<Byte> {
                for byte in slice { take(byte.bitPattern) }
            } else {
                for byte in bytes { take(byte.bitPattern) }
            }
        }

        mutating func replaceSubrange<Bytes: Swift.Collection<Byte>>(_ subrange: Range<String.Index>, with bytes: Bytes) {
            let rest = [Byte](self[subrange.upperBound...])
            string.removeSubrange(subrange.lowerBound...)
            append(contentsOf: bytes)
            append(contentsOf: rest)
        }
    }
#endif
