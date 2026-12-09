import Foundation

import BaseDomain

public protocol LandingUseCase {
    func resolve(_ destination: LandingDestination) async -> LandingResolution
}

public final class DefaultLandingUseCase: LandingUseCase {

    private let ticketDetailUseCase: TicketDetailUseCase
    private let joinCapsuleUseCase: JoinCapsuleUseCase

    public init(
        ticketDetailUseCase: TicketDetailUseCase,
        joinCapsuleUseCase: JoinCapsuleUseCase
    ) {
        self.ticketDetailUseCase = ticketDetailUseCase
        self.joinCapsuleUseCase = joinCapsuleUseCase
    }

    public func resolve(_ destination: LandingDestination) async -> LandingResolution {
        switch destination {
        case .memberList(let capsuleId):
            guard await isAccessible(capsuleId: capsuleId) else { return .none }
            return .memberList(capsuleId: capsuleId)

        case .ticketDetail(let capsuleId):
            guard await isAccessible(capsuleId: capsuleId) else { return .none }
            return .ticketDetail(capsuleId: capsuleId)

        case .openCapsule(let capsuleId):
            guard let detail = try? await ticketDetailUseCase.fetchDetail(capsuleId: capsuleId),
                  detail.timeCapsuleStatus == .opened
            else {
                return .none
            }
            return .openCapsule(capsuleId: capsuleId)

        case .invite(let capsuleId):
            do {
                _ = try await joinCapsuleUseCase.join(capsuleId: capsuleId)
                return .ticketDetail(capsuleId: capsuleId)
            } catch {
                guard await isAccessible(capsuleId: capsuleId) else {
                    return Self.unavailableResolution(for: error)
                }
                return .ticketDetail(capsuleId: capsuleId)
            }
        }
    }

    private static func unavailableResolution(for error: Error) -> LandingResolution {
        guard let joinError = error as? JoinCapsuleError, joinError == .alreadyBuried else {
            return .inviteUnavailable
        }
        return .inviteAlreadyBuried
    }

    private func isAccessible(capsuleId: Int) async -> Bool {
        return (try? await ticketDetailUseCase.fetchDetail(capsuleId: capsuleId)) != nil
    }
}
