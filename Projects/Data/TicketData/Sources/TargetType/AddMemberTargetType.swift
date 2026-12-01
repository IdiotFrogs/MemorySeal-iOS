import Foundation
import Moya

import BaseData

public enum AddMemberTargetType {
    case inviteToTimeCapsule(capsuleId: Int)
    case fetchCollaborators(capsuleId: Int, page: Int, size: Int)
    case searchCollaborators(capsuleId: Int, nickname: String, page: Int, size: Int)
    case delegateHost(capsuleId: Int, targetUserId: Int)
    case kickContributor(capsuleId: Int, targetUserId: Int)
    case fetchTimeCapsuleStatus(capsuleId: Int)
}

extension AddMemberTargetType: BaseTargetType {
    public var path: String {
        switch self {
        case .inviteToTimeCapsule(let capsuleId):
            return "/time-capsules/\(capsuleId)/invite"
        case .fetchCollaborators(let capsuleId, _, _):
            return "/time-capsules/\(capsuleId)/collaborators"
        case .searchCollaborators(let capsuleId, _, _, _):
            return "/time-capsules/\(capsuleId)/collaborators/search"
        case .delegateHost(let capsuleId, let targetUserId):
            return "/time-capsules/\(capsuleId)/delegation/\(targetUserId)"
        case .kickContributor(let capsuleId, let targetUserId):
            return "/time-capsules/\(capsuleId)/contributors/\(targetUserId)"
        case .fetchTimeCapsuleStatus(let capsuleId):
            return "/time-capsules/\(capsuleId)/status"
        }
    }

    public var method: Moya.Method {
        switch self {
        case .inviteToTimeCapsule:
            return .post
        case .fetchCollaborators, .searchCollaborators, .fetchTimeCapsuleStatus:
            return .get
        case .delegateHost:
            return .put
        case .kickContributor:
            return .delete
        }
    }

    public var task: Moya.Task {
        switch self {
        case .fetchCollaborators(_, let page, let size):
            return .requestParameters(
                parameters: ["page": page, "size": size],
                encoding: URLEncoding.queryString
            )
        case .searchCollaborators(_, let nickname, let page, let size):
            return .requestParameters(
                parameters: ["nickname": nickname, "page": page, "size": size],
                encoding: URLEncoding.queryString
            )
        case .inviteToTimeCapsule, .delegateHost, .kickContributor, .fetchTimeCapsuleStatus:
            return .requestPlain
        }
    }

    public var headers: [String: String]? {
        return nil
    }

    public var isNeededAccessToken: Bool {
        switch self {
        case .inviteToTimeCapsule, .fetchCollaborators, .searchCollaborators, .delegateHost, .kickContributor, .fetchTimeCapsuleStatus:
            return true
        }
    }
}
