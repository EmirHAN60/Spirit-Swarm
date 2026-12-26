import Foundation

/// The same numbers for the same seed, in Swift and in the browser version (mulberry32).
struct SeededRandom {
    private var state: UInt32

    init(seed: UInt32) { state = seed }

    /// From 0 up to, but not including, 1.
    mutating func next() -> Double {
        state = state &+ 0x6D2B_79F5
        var value = state
        value = (value ^ (value >> 15)) &* (value | 1)
        value ^= value &+ (value ^ (value >> 7)) &* (value | 61)
        return Double(value ^ (value >> 14)) / 4_294_967_296
    }
}
