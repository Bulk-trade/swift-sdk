import Foundation

/// Fixed-capacity circular buffer. O(1) append, O(n) ordered read.
public struct RingBuffer<Element> {
    private var storage: [Element?]
    private var head: Int = 0
    public private(set) var count: Int = 0
    public let capacity: Int

    public init(capacity: Int) {
        precondition(capacity > 0)
        self.capacity = capacity
        self.storage = Array(repeating: nil, count: capacity)
    }

    public mutating func append(_ element: Element) {
        storage[head] = element
        head = (head + 1) % capacity
        count = min(count + 1, capacity)
    }

    public mutating func removeAll() {
        storage = Array(repeating: nil, count: capacity)
        head = 0
        count = 0
    }

    /// Returns elements in insertion order (oldest first).
    public var elements: [Element] {
        guard count > 0 else { return [] }
        if count < capacity {
            return (0..<count).compactMap { storage[$0] }
        }
        let tail = (head..<capacity).compactMap { storage[$0] }
        let front = (0..<head).compactMap { storage[$0] }
        return tail + front
    }

    public var latest: Element? {
        guard count > 0 else { return nil }
        let index = (head - 1 + capacity) % capacity
        return storage[index]
    }
}
