//
//  InviteShareContentFactory.swift
//  TicketPresentation
//
//  Created by 선민재 on 12/31/26.
//  Copyright © 2026 MemorySeal. All rights reserved.
//

import Foundation

import BaseDomain
import TicketDomain

enum InviteShareContentError: Error {
    case linkUnavailable
    case fetchFailed

    var message: String {
        switch self {
        case .linkUnavailable:
            return "참여 링크를 만들 수 없습니다"
        case .fetchFailed:
            return "참여 링크를 가져올 수 없습니다"
        }
    }
}

struct InviteShareContentFactory {
    private let capsuleId: Int
    private let addMemberUseCase: AddMemberUseCase
    private let ticketDetailUseCase: TicketDetailUseCase

    init(
        capsuleId: Int,
        addMemberUseCase: AddMemberUseCase,
        ticketDetailUseCase: TicketDetailUseCase
    ) {
        self.capsuleId = capsuleId
        self.addMemberUseCase = addMemberUseCase
        self.ticketDetailUseCase = ticketDetailUseCase
    }

    func make() async throws -> InviteShareContent {
        let code: String
        let ticketDetail: TicketDetailEntity
        do {
            async let inviteCodeResult = addMemberUseCase.inviteToTimeCapsule(capsuleId: capsuleId)
            async let ticketDetailResult = ticketDetailUseCase.fetchDetail(capsuleId: capsuleId)
            (code, ticketDetail) = try await (inviteCodeResult, ticketDetailResult)
        } catch {
            throw InviteShareContentError.fetchFailed
        }

        guard let link = LandingLinkBuilder.inviteLink(code: code, capsuleId: capsuleId) else {
            throw InviteShareContentError.linkUnavailable
        }

        let title = "\(ticketDetail.title)에서 초대가 왔어요!"
        return InviteShareContent(
            title: title,
            message: "\(title)\n초대 코드: \(code)",
            link: link,
            thumbnailUrl: ticketDetail.mainImageUrl.flatMap { URL(string: $0) }
        )
    }
}
