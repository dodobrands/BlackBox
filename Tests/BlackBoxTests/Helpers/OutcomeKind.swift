import Foundation
@testable import BlackBox

/// `Outcome` carries `any Error` and can't be compared directly, so tests compare its kind and its error apart.
enum OutcomeKind: Equatable {
    case success
    case failure
    case cancellation
}

extension BlackBox.EndEvent.Outcome {
    var kind: OutcomeKind {
        switch self {
        case .success: return .success
        case .failure: return .failure
        case .cancellation: return .cancellation
        }
    }

    var error: (any Error)? {
        switch self {
        case .success: return nil
        case .failure(let error), .cancellation(let error): return error
        }
    }
}
