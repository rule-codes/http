public import IETF_RFC_9110

extension IETF.RFC.`9110`.Message.Frame {
    // UNFROZEN: a list of failure kinds that will grow
    public enum Error: Swift.Error, Sendable, Hashable {
        case malformed
    }
}
