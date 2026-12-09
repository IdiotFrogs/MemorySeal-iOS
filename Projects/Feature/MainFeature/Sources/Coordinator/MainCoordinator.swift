//
//  MainCoordinator.swift
//  MainFeature
//
//  Created by 선민재 on 4/13/26.
//  Copyright © 2026 MemorySeal. All rights reserved.
//

import UIKit

import HomeFeature
import ProfileFeature
import CreateTicketFeature
import TicketFeature
import BaseDomain
import TicketDomain
import DesignSystem

public final class MainCoordinator {
    public struct Dependency {
        public let didRequestLogout: () -> Void

        public init(didRequestLogout: @escaping () -> Void) {
            self.didRequestLogout = didRequestLogout
        }
    }

    private let navigationController: UINavigationController
    private var homeCoordinator: HomeCoordinator?
    private var profileCoordinator: ProfileCoordinator?
    private var ticketCoordinator: TicketCoordinator?
    private var createTicketCoordinator: CreateTicketCoordinator?
    private let dependency: Dependency
    private let mainDIContainer: MainDIContainer = .init()
    private lazy var landingUseCase: LandingUseCase = mainDIContainer.makeLandingUseCase()

    public init(with navigationController: UINavigationController, dependency: Dependency) {
        self.navigationController = navigationController
        self.dependency = dependency
    }

    public func start() {
        let homeDependency = HomeCoordinator.Dependency(
            moveToCreateTicket: moveToCreateTicketCoordinator,
            moveToProfile: moveToProfileCoordinator,
            moveToTicket: moveToTicketCoordinator,
            moveToOpenCapsule: moveToOpenCapsuleCoordinator
        )
        let coordinator = HomeCoordinator(with: navigationController, dependency: homeDependency)
        homeCoordinator = coordinator
        coordinator.start()
    }

    private func moveToProfileCoordinator() {
        let profileDependency = ProfileCoordinator.Dependency(
            moveToBack: { [weak self] in
                self?.navigationController.popViewController(animated: true)
                self?.profileCoordinator = nil
            },
            didLogout: { [weak self] in
                self?.profileCoordinator = nil
                self?.dependency.didRequestLogout()
            },
            didEditProfile: { [weak self] in
                self?.homeCoordinator?.refreshProfile()
            }
        )
        let coordinator = ProfileCoordinator(with: navigationController, dependency: profileDependency)
        profileCoordinator = coordinator
        coordinator.start()
    }

    private func moveToCreateTicketCoordinator() {
        let createTicketDependency = CreateTicketCoordinator.Dependency(
            moveToTicket: { [weak self] capsuleId in
                self?.moveToTicketCoordinator(capsuleId: capsuleId)
            }
        )
        let coordinator = CreateTicketCoordinator(
            with: navigationController,
            dependency: createTicketDependency
        )
        createTicketCoordinator = coordinator
        coordinator.start()
    }

    private func moveToTicketCoordinator(capsuleId: Int) {
        let coordinator = makeTicketCoordinator(capsuleId: capsuleId)
        ticketCoordinator = coordinator
        coordinator.start()
    }

    private func moveToOpenCapsuleCoordinator(capsuleId: Int, ticketImageUrl: String? = nil) {
        let coordinator = makeTicketCoordinator(capsuleId: capsuleId)
        ticketCoordinator = coordinator
        coordinator.startOpenFlow(ticketImageUrl: ticketImageUrl)
    }

    private func moveToMemberListCoordinator(capsuleId: Int) {
        let coordinator = makeTicketCoordinator(capsuleId: capsuleId)
        ticketCoordinator = coordinator
        coordinator.startMemberList()
    }

    private func makeTicketCoordinator(capsuleId: Int) -> TicketCoordinator {
        TicketCoordinator(with: navigationController, capsuleId: capsuleId)
    }

    // MARK: - Landing

    public func land(_ destination: LandingDestination) {
        Task { [weak self] in
            guard let self else { return }
            let resolution = await self.landingUseCase.resolve(destination)
            await MainActor.run {
                self.route(resolution)
            }
        }
    }

    private func route(_ resolution: LandingResolution) {
        if case .none = resolution { return }
        if case .inviteUnavailable = resolution {
            showInviteErrorToast(message: "참여할 수 없는 티켓입니다.")
            return
        }
        if case .inviteAlreadyBuried = resolution {
            showInviteErrorToast(message: "이미 묻은 타임캡슐에는 참여할 수 없어요.")
            return
        }

        navigationController.popToRootViewController(animated: false)

        switch resolution {
        case .memberList(let capsuleId):
            moveToMemberListCoordinator(capsuleId: capsuleId)
        case .openCapsule(let capsuleId):
            moveToOpenCapsuleCoordinator(capsuleId: capsuleId)
        case .ticketDetail(let capsuleId):
            moveToTicketCoordinator(capsuleId: capsuleId)
        case .inviteUnavailable, .inviteAlreadyBuried, .none:
            break
        }
    }

    private func showInviteErrorToast(message: String) {
        var visibleViewController: UIViewController = navigationController
        while let presentedViewController = visibleViewController.presentedViewController {
            visibleViewController = presentedViewController
        }
        let targetViewController = visibleViewController === navigationController
            ? navigationController.topViewController
            : visibleViewController
        guard let view = targetViewController?.view else { return }
        ToastView.show(on: view, message: message, style: .error)
    }
}
