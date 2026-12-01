import Foundation

import BaseData
import BaseDomain
import TicketDomain

public final class DefaultAddMemberRepository: AddMemberRepository {

    private let provider: DefaultProvider<AddMemberTargetType>

    public init(provider: DefaultProvider<AddMemberTargetType>) {
        self.provider = provider
    }

    public func inviteToTimeCapsule(capsuleId: Int) async throws -> String {
        let result = await provider.request(.inviteToTimeCapsule(capsuleId: capsuleId))

        let responseDTO = try ResultHandler.handleResult(
            result: result,
            responseType: InviteCodeResponseDTO.self,
            errorType: AddMemberError.self
        )

        return responseDTO.code
    }

    public func fetchCollaborators(
        capsuleId: Int,
        page: Int,
        size: Int
    ) async throws -> CollaboratorPageEntity {
        let result = await provider.request(.fetchCollaborators(capsuleId: capsuleId, page: page, size: size))

        let responseDTO = try ResultHandler.handleResult(
            result: result,
            responseType: CollaboratorListResponseDTO.self,
            errorType: AddMemberError.self
        )

        return responseDTO.toDomain
    }

    public func searchCollaborators(
        capsuleId: Int,
        nickname: String,
        page: Int,
        size: Int
    ) async throws -> CollaboratorPageEntity {
        let result = await provider.request(
            .searchCollaborators(capsuleId: capsuleId, nickname: nickname, page: page, size: size)
        )

        let responseDTO = try ResultHandler.handleResult(
            result: result,
            responseType: CollaboratorListResponseDTO.self,
            errorType: AddMemberError.self
        )

        return responseDTO.toDomain
    }

    public func delegateHost(capsuleId: Int, targetUserId: Int) async throws {
        let result = await provider.request(.delegateHost(capsuleId: capsuleId, targetUserId: targetUserId))
        try ResultHandler.handleResult(result: result, errorType: AddMemberError.self)
    }

    public func kickContributor(capsuleId: Int, targetUserId: Int) async throws {
        let result = await provider.request(.kickContributor(capsuleId: capsuleId, targetUserId: targetUserId))
        try ResultHandler.handleResult(result: result, errorType: AddMemberError.self)
    }

    public func fetchTimeCapsuleStatus(capsuleId: Int) async throws -> TimeCapsuleStatus {
        let result = await provider.request(.fetchTimeCapsuleStatus(capsuleId: capsuleId))
        try ResultHandler.handleResult(result: result, errorType: AddMemberError.self)

        guard case .success(let response) = result,
              let status = TimeCapsuleStatus(responseData: response.data) else {
            throw AddMemberError.defaultError
        }
        return status
    }
}

private extension TimeCapsuleStatus {
    init?(responseData: Data) {
        if let decoded = try? JSONDecoder().decode(String.self, from: responseData) {
            self.init(rawValue: decoded)
            return
        }
        guard let raw = String(data: responseData, encoding: .utf8) else { return nil }
        self.init(rawValue: raw.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
