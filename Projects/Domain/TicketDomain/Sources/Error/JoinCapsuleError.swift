import BaseDomain

public enum JoinCapsuleError: DomainError {
    case defaultError
    case alreadyBuried

    public init(errorResponse: ErrorResponseEntity) {
        switch errorResponse.error {
        case "ALREADY_BURIED":
            self = .alreadyBuried
        default:
            self = .defaultError
        }
    }
}
