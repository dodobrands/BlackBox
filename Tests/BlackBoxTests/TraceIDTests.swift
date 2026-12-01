import XCTest
@testable import BlackBox

final class TraceIDTests: XCTestCase {
    func test_spanID_description_isSixteenLowercaseHexDigits() {
        let spanID = BlackBox.SpanID(rawValue: 0xb7ad_6b71_6920_3331)
        XCTAssertEqual(spanID.description, "b7ad6b7169203331")
    }

    func test_spanID_description_keepsLeadingZeroes() {
        let spanID = BlackBox.SpanID(rawValue: 0x00f0_67aa_0ba9_02b7)
        XCTAssertEqual(spanID.description, "00f067aa0ba902b7")
    }

    func test_traceID_description_isThirtyTwoLowercaseHexDigits() {
        let traceID = BlackBox.TraceID(high: 0x4bf9_2f35_77b3_4da6, low: 0xa3ce_929d_0e0e_4736)
        XCTAssertEqual(traceID.description, "4bf92f3577b34da6a3ce929d0e0e4736")
    }

    func test_traceID_description_keepsLeadingZeroesOfBothHalves() {
        let traceID = BlackBox.TraceID(high: 0x0af7_6519_16cd_43dd, low: 0x0048_eb21_1c80_319c)
        XCTAssertEqual(traceID.description, "0af7651916cd43dd0048eb211c80319c")
    }

    func test_spanID_random_drawsAgainWhenGeneratorReturnsZero() {
        var generator = SequenceGenerator([0, 0, 0x2a])
        let spanID = BlackBox.SpanID.random(using: &generator)
        XCTAssertEqual(spanID.description, "000000000000002a")
    }

    func test_traceID_random_drawsAgainWhenBothHalvesAreZero() {
        var generator = SequenceGenerator([0, 0, 0, 7])
        let traceID = BlackBox.TraceID.random(using: &generator)
        XCTAssertEqual(traceID.description, "00000000000000000000000000000007")
    }

    func test_traceID_random_keepsIDWithOnlyOneZeroHalf() {
        var generator = SequenceGenerator([5, 0])
        let traceID = BlackBox.TraceID.random(using: &generator)
        XCTAssertEqual(traceID.description, "00000000000000050000000000000000")
    }

    func test_spanID_random_differsBetweenCalls() {
        XCTAssertNotEqual(BlackBox.SpanID.random(), BlackBox.SpanID.random())
    }

    func test_traceID_random_differsBetweenCalls() {
        XCTAssertNotEqual(BlackBox.TraceID.random(), BlackBox.TraceID.random())
    }
}

/// Replays fixed values, so tests can feed the zeroes that a real generator almost never returns.
private struct SequenceGenerator: RandomNumberGenerator {
    private var values: [UInt64]

    init(_ values: [UInt64]) {
        self.values = values
    }

    mutating func next() -> UInt64 {
        values.removeFirst()
    }
}
