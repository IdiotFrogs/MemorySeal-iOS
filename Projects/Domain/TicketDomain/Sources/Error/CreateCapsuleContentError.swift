import Foundation

import BaseDomain

public enum CreateCapsuleContentError: DomainError, LocalizedError {
    case defaultError
    case alreadyBuried

    public var errorDescription: String? {
        switch self {
        case .defaultError:
            return nil
        case .alreadyBuried:
            return "이미 묻은 타임캡슐에는 추억을 남길 수 없어요."
        }
    }

    public init(errorResponse: BaseDomain.ErrorResponseEntity) {
        switch errorResponse.error {
        case "ALREADY_BURIED":
            self = .alreadyBuried
        default:
            self = .defaultError
        }
    }
}
