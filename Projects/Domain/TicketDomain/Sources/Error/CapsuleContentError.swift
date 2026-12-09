import Foundation

import BaseDomain

public enum CapsuleContentError: DomainError, LocalizedError {
    case defaultError
    case accessDenied
    case alreadyBuried

    public var errorDescription: String? {
        switch self {
        case .defaultError:
            return nil
        case .accessDenied:
            return "이 추억에 대한 권한이 없어요."
        case .alreadyBuried:
            return "이미 묻은 타임캡슐에는 추억을 남길 수 없어요."
        }
    }

    public init(errorResponse: BaseDomain.ErrorResponseEntity) {
        switch errorResponse.error {
        case "ACCESS_DENIED":
            self = .accessDenied
        case "ALREADY_BURIED":
            self = .alreadyBuried
        default:
            self = .defaultError
        }
    }
}
