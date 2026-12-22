public import Byte
public import IETF_RFC_9110
import IETF_RFC_9112

extension HTTP {
    public struct Exchange: Sendable, Equatable {
        public var request: IETF.RFC.`9110`.Message.Request<[Byte]>

        public var response: IETF.RFC.`9110`.Message.Response<[Byte]>

        public init(
            request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            response: IETF.RFC.`9110`.Message.Response<[Byte]>
        ) {
            self.request = request
            self.response = response
        }
    }
}

extension HTTP.Exchange {
    public init(
        _ request: IETF.RFC.`9110`.Message.Request<[Byte]>,
        answering site: (IETF.RFC.`9110`.Message.Request<[Byte]>) async -> IETF.RFC.`9110`.Message.Response<[Byte]>
    ) async {
        self.init(request: request, response: await site(request))
    }

    public init(_ exchange: Self, redacting redaction: Redaction) {
        self.init(
            request: IETF.RFC.`9110`.Message.Request(
                method: exchange.request.method,
                target: exchange.request.target,
                headers: redaction.redacted(exchange.request.headers),
                content: exchange.request.content,
                trailers: exchange.request.trailers
            ),
            response: IETF.RFC.`9110`.Message.Response(
                status: exchange.response.status,
                reason: exchange.response.reason,
                headers: redaction.redacted(exchange.response.headers),
                content: exchange.response.content,
                trailers: exchange.response.trailers
            )
        )
    }
}

extension HTTP.Exchange: CustomStringConvertible {
    public var description: String {
        var text: [Byte] = []
        text.reserveCapacity(capacity)
        do throws(IETF.RFC.`9112`.Request.Target.Error) {
            Self.write(try IETF.RFC.`9112`.Message.Request(Self.framed(request)), into: &text)
        } catch {
            text.append(contentsOf: "\(request.method) \(request.target): \(error)".utf8.lazy.map(Byte.init(bitPattern:)))
        }
        text.append(Self.feed)
        text.append(Self.feed)
        var response = IETF.RFC.`9112`.Message.Response(self.response)
        response.reason = response.reason ?? IETF.RFC.`9110`.Status.Reason(response.status)
        response.headers = Self.ordered(response.headers)
        Self.write(response, answering: request.method, into: &text)
        return String(decoding: text, as: UTF8.self)
    }

    private var capacity: Int {
        var capacity = 256 + (request.content?.count ?? 0) + (response.content?.count ?? 0)
        for field in request.headers { capacity += field.name.description.utf8.count + field.value.utf8.count + 4 }
        for field in response.headers { capacity += field.name.description.utf8.count + field.value.utf8.count + 4 }
        return capacity
    }
}

extension HTTP.Exchange {
    public static func ordered(_ headers: IETF.RFC.`9110`.Message.Headers) -> IETF.RFC.`9110`.Message.Headers {
        IETF.RFC.`9110`.Message.Headers(
            headers.enumerated()
                .sorted { ($0.element.name.description.lowercased(), $0.offset) < ($1.element.name.description.lowercased(), $1.offset) }
                .map(\.element)
        )
    }

    static func framed(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> IETF.RFC.`9110`.Message.Request<[Byte]> {
        var request = request
        let content = request.content ?? []
        if !content.isEmpty, request.headers[.contentLength].isEmpty, request.headers[.transferEncoding].isEmpty {
            request.headers.append(
                IETF.RFC.`9110`.Field(name: .contentLength, value: IETF.RFC.`9110`.Field.Value(unchecked: "\(content.count)"))
            )
        }
        request.headers = ordered(request.headers)
        return request
    }

    private static let feed = Byte(bitPattern: 0x0A)

    static func write(_ request: IETF.RFC.`9112`.Message.Request<[Byte]>, into text: inout [Byte]) {
        let start = text.count
        do throws(IETF.RFC.`9112`.Request.Head.Error) {
            try request.serialize(into: &text)
        } catch {
            text.removeSubrange(start...)
            text.append(contentsOf: "\(request.method) \(request.target): \(error)".utf8.lazy.map(Byte.init(bitPattern:)))
            return
        }
        fold(from: start, in: &text)
    }

    static func write(
        _ response: IETF.RFC.`9112`.Message.Response<[Byte]>,
        answering method: IETF.RFC.`9110`.Method,
        into text: inout [Byte]
    ) {
        let start = text.count
        do throws(IETF.RFC.`9112`.Response.Head.Error) {
            try response.serialize(answering: method, into: &text)
        } catch {
            text.removeSubrange(start...)
            text.append(contentsOf: "\(response.status.code): \(error)".utf8.lazy.map(Byte.init(bitPattern:)))
            return
        }
        fold(from: start, in: &text)
    }

    static func fold(from start: Int, in text: inout [Byte]) {
        let end = Self.end(of: text, from: start)
        let octets = text.count - end
        if octets > 0, !isText(text[end...]) {
            text.replaceSubrange(end..., with: "(\(octets) octets)".utf8.lazy.map(Byte.init(bitPattern:)))
        }
        var target = start
        for index in start..<end {
            if text[index].bitPattern == 0x0D, index + 1 < end, text[index + 1] == feed { continue }
            text[target] = text[index]
            target += 1
        }
        text.removeSubrange((octets > 0 ? target : target - 2)..<end)
    }

    static func isText(_ bytes: ArraySlice<Byte>) -> Bool {
        var units = bytes.lazy.map(\.bitPattern).makeIterator()
        var decoder = UTF8()
        while true {
            switch decoder.decode(&units) {
            case .scalarValue: continue
            case .emptyInput: return true
            case .error: return false
            }
        }
    }

    static func end(of text: [Byte], from start: Int) -> Int {
        var index = start
        while index + 4 <= text.count {
            if text[index].bitPattern == 0x0D, text[index + 1] == feed, text[index + 2].bitPattern == 0x0D, text[index + 3] == feed {
                return index + 4
            }
            index += 1
        }
        return text.count
    }
}
