#if Exchange || Test
    public import Byte
    public import HTTP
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
            var text = HTTP.Exchange.Text(capacity: capacity)
            let request = Self.framed(self.request)
            do throws(IETF.RFC.`9112`.Request.Target.Error) {
                let target = try IETF.RFC.`9112`.Request.Target(request.target)
                Self.write(request, to: target, into: &text)
            } catch {
                text.string += "\(request.method) \(request.target): \(error)"
            }
            text.string += "\n\n"
            Self.write(response, answering: request.method, into: &text)
            return text.string
        }

        private var capacity: Int {
            var capacity = 256 + (request.content?.count ?? 0) + (response.content?.count ?? 0)
            for field in request.headers { capacity += field.name.description.utf8.count + field.value.text.utf8.count + 4 }
            for field in response.headers { capacity += field.name.description.utf8.count + field.value.text.utf8.count + 4 }
            for field in request.trailers { capacity += field.name.description.utf8.count + field.value.text.utf8.count + 4 }
            for field in response.trailers { capacity += field.name.description.utf8.count + field.value.text.utf8.count + 4 }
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

        static func write(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            to target: IETF.RFC.`9112`.Request.Target,
            into text: inout HTTP.Exchange.Text
        ) {
            text.open()
            do throws(IETF.RFC.`9112`.Request.Head.Error) {
                let head = try IETF.RFC.`9112`.Request.Head(
                    line: IETF.RFC.`9112`.Request.Line(method: request.method, target: target),
                    framing: request.headers
                )
                try IETF.RFC.`9112`.Request.Head.Coder<ArraySlice<Byte>, HTTP.Exchange.Text>().serialize(head, into: &text)
                do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
                    try write(request.content ?? [], trailers: request.trailers, framed: head.length, into: &text)
                } catch {
                    throw .transferEncoding("chunked")
                }
            } catch {
                text.discard()
                text.string += "\(request.method) \(target): \(error)"
                return
            }
            text.close()
        }

        static func write(
            _ response: IETF.RFC.`9110`.Message.Response<[Byte]>,
            answering method: IETF.RFC.`9110`.Method,
            into text: inout HTTP.Exchange.Text
        ) {
            text.open()
            do throws(IETF.RFC.`9112`.Response.Head.Error) {
                let head = try IETF.RFC.`9112`.Response.Head(
                    line: IETF.RFC.`9112`.Response.Line(
                        status: response.status,
                        reason: response.reason ?? IETF.RFC.`9110`.Status.Reason(response.status)
                    ),
                    framing: ordered(response.headers),
                    answering: method
                )
                try IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, HTTP.Exchange.Text>(answering: method)
                    .serialize(head, into: &text)
                do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
                    try write(response.content ?? [], trailers: response.trailers, framed: head.length, into: &text)
                } catch {
                    throw .transferEncoding("chunked")
                }
            } catch {
                text.discard()
                text.string += "\(response.status.code): \(error)"
                return
            }
            text.close()
        }

        private static func write(
            _ content: [Byte],
            trailers: IETF.RFC.`9110`.Message.Trailers,
            framed length: IETF.RFC.`9112`.Message.Body.Length,
            into text: inout HTTP.Exchange.Text
        ) throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
            switch length {
            case .chunked:
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder<ArraySlice<Byte>, HTTP.Exchange.Text>()
                    .serialize(
                        IETF.RFC.`9112`.Transfer.Coding.Chunked.Result(data: content, extensions: [], trailers: Array(trailers)),
                        into: &text
                    )

            case .none:
                return

            case .length, .untilClose, .tunnel:
                text.append(contentsOf: content)
            }
        }
    }

    extension HTTP.Exchange: Swift.Hashable {}
#endif
