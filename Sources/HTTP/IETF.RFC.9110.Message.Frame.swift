public import Byte
public import IETF_RFC_9110

extension IETF.RFC.`9110`.Message {
    public enum Frame {}
}

extension IETF.RFC.`9110`.Message.Frame {
    public static func request(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> [UInt8] {
        let content = request.content ?? []
        var frame: [UInt8] = []
        frame.reserveCapacity(256 + content.count)
        append(request.method.description, to: &frame)
        append("\n", to: &frame)
        append(request.target.reference ?? "/", to: &frame)
        append("\n", to: &frame)
        append(request.headers, to: &frame)
        append("\n", to: &frame)
        frame.append(contentsOf: content.lazy.map { $0.bitPattern })
        return frame
    }

    public static func response(_ response: IETF.RFC.`9110`.Message.Response<[Byte]>) -> [UInt8] {
        let content = response.content ?? []
        var frame: [UInt8] = []
        frame.reserveCapacity(256 + content.count)
        append(String(response.status.code), to: &frame)
        append("\n", to: &frame)
        append(response.headers, to: &frame)
        append("\n", to: &frame)
        frame.append(contentsOf: content.lazy.map { $0.bitPattern })
        return frame
    }

    public static func response(_ bytes: [UInt8]) throws(Error) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
        var rest = bytes[...]
        guard let status = cut(&rest, at: 0x0A), let code = Int(String(decoding: status, as: UTF8.self)) else {
            throw .malformed
        }
        var fields: [IETF.RFC.`9110`.Field] = []
        while true {
            guard var line = cut(&rest, at: 0x0A) else { throw .malformed }
            if line.isEmpty { break }
            guard let name = cut(&line, at: 0x3A) else { throw .malformed }
            let value = line.map { Byte(bitPattern: $0) }
            do {
                fields.append(IETF.RFC.`9110`.Field(name: try .init(String(decoding: name, as: UTF8.self)), value: try .init(value)))
            } catch {
                throw .malformed
            }
        }
        let body = rest.map { Byte(bitPattern: $0) }
        return IETF.RFC.`9110`.Message.Response(
            status: IETF.RFC.`9110`.Status(code),
            headers: IETF.RFC.`9110`.Message.Headers(fields),
            content: body.isEmpty ? nil : body
        )
    }

    private static func cut(_ rest: inout ArraySlice<UInt8>, at separator: UInt8) -> ArraySlice<UInt8>? {
        guard let end = rest.firstIndex(of: separator) else { return nil }
        let head = rest[..<end]
        rest = rest[end...].dropFirst()
        return head
    }

    private static func append(_ text: String, to frame: inout [UInt8]) {
        frame.append(contentsOf: text.utf8)
    }

    private static func append(_ headers: IETF.RFC.`9110`.Message.Headers, to frame: inout [UInt8]) {
        for field in headers {
            append(field.name.description, to: &frame)
            append(": ", to: &frame)
            if field.value.isText {
                append(field.value.text, to: &frame)
            } else {
                frame.append(contentsOf: field.value.bytes.lazy.map { $0.bitPattern })
            }
            append("\n", to: &frame)
        }
    }
}
