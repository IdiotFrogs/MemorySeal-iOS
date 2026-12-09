import Foundation
import RxSwift
import RxCocoa
import RxRelay

import BaseDomain
import TicketDomain
import ThridPartyLib

public final class MyTicketMessagesViewModel {

    // MARK: - Action

    public struct Action {
        public let moveToPreview: () -> Void

        public init(moveToPreview: @escaping () -> Void) {
            self.moveToPreview = moveToPreview
        }
    }

    // MARK: - Properties

    private let action: Action
    private let capsuleId: Int
    private let capsuleContentUseCase: CapsuleContentUseCase
    private let userUseCase: UserUseCase
    private let contents: BehaviorRelay<[CapsuleContent]> = BehaviorRelay(value: [])
    private let textSaveFailure: PublishRelay<String> = PublishRelay()
    private let errorMessage: PublishRelay<String> = PublishRelay()
    private let myNickname: BehaviorRelay<String> = BehaviorRelay(value: "")

    public var textSaveFailureSignal: Signal<String> {
        return textSaveFailure.asSignal()
    }

    public var errorMessageSignal: Signal<String> {
        return errorMessage.asSignal()
    }

    public var ownerNickname: String {
        return myNickname.value
    }

    // MARK: - Init

    public init(
        action: Action,
        capsuleId: Int,
        capsuleContentUseCase: CapsuleContentUseCase,
        userUseCase: UserUseCase
    ) {
        self.action = action
        self.capsuleId = capsuleId
        self.capsuleContentUseCase = capsuleContentUseCase
        self.userUseCase = userUseCase
    }

    // MARK: - Preview

    public func moveToPreview() {
        action.moveToPreview()
    }

    // MARK: - Fetch

    public func fetchContents() {
        Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await capsuleContentUseCase.fetchMyContents(capsuleId: capsuleId)
                await MainActor.run {
                    self.contents.accept(result)
                }
            } catch {
                await MainActor.run {
                    self.errorMessage.accept("메시지를 불러오지 못했습니다.")
                }
            }
        }
    }

    public func fetchMyNickname() {
        Task { [weak self] in
            guard let self else { return }
            guard let userInfo = try? await userUseCase.fetchUserInfo() else { return }
            await MainActor.run {
                self.myNickname.accept(userInfo.nickname)
            }
        }
    }

    // MARK: - Output

    public func textContents() -> Driver<[CapsuleContent]> {
        return contents
            .map { items in
                items.filter {
                    if case .text = $0 { return true }
                    return false
                }
            }
            .asDriver(onErrorJustReturn: [])
    }

    public func photoImageUrls() -> Driver<[String]> {
        return contents
            .map { items in
                items.flatMap { $0.imageUrls }
            }
            .asDriver(onErrorJustReturn: [])
    }

    // MARK: - Create

    public func createTextContent(_ text: String) {
        Task { [weak self] in
            guard let self else { return }
            do {
                let created = try await capsuleContentUseCase.createText(capsuleId: capsuleId, content: text)
                await MainActor.run {
                    self.contents.accept(self.contents.value + [created])
                    AnalyticsLogger.log(.addMessage(type: .text))
                }
            } catch {
                await MainActor.run {
                    guard let message = Self.serverErrorMessage(for: error) else {
                        self.textSaveFailure.accept(text)
                        return
                    }
                    self.errorMessage.accept(message)
                }
            }
        }
    }

    public func createPhotoContent(_ images: [Data]) {
        guard !images.isEmpty else { return }
        Task { [weak self] in
            guard let self else { return }
            do {
                _ = try await capsuleContentUseCase.createPhotos(capsuleId: capsuleId, images: images)
                let result = try await capsuleContentUseCase.fetchMyContents(capsuleId: capsuleId)
                await MainActor.run {
                    self.contents.accept(result)
                    AnalyticsLogger.log(.addMessage(type: .image))
                }
            } catch {
                await MainActor.run {
                    self.errorMessage.accept(Self.message(for: error, fallback: "사진 저장에 실패했습니다."))
                }
            }
        }
    }

    // MARK: - Update

    public func updateTextContent(contentId: Int, content: String) {
        Task { [weak self] in
            guard let self else { return }
            do {
                let updated = try await capsuleContentUseCase.updateText(contentId: contentId, content: content)
                await MainActor.run {
                    let newContents = self.contents.value.map { item -> CapsuleContent in
                        return item.id == updated.id ? updated : item
                    }
                    self.contents.accept(newContents)
                }
            } catch {
                await MainActor.run {
                    self.errorMessage.accept(Self.message(for: error, fallback: "메시지 수정에 실패했습니다."))
                }
            }
        }
    }

    // MARK: - Delete

    public func deleteTextContents(_ ids: Set<Int>) {
        guard !ids.isEmpty else { return }
        Task { [weak self] in
            guard let self else { return }
            do {
                try await capsuleContentUseCase.delete(contentIds: Array(ids), fileIds: [])
                await MainActor.run {
                    let remaining = self.contents.value.filter { item in
                        if case .text(let id, _) = item {
                            return !ids.contains(id)
                        }
                        return true
                    }
                    self.contents.accept(remaining)
                }
            } catch {
                await MainActor.run {
                    self.errorMessage.accept(Self.message(for: error, fallback: "메시지 삭제에 실패했습니다."))
                }
            }
        }
    }

    public func deletePhotoUrls(_ urls: Set<String>) {
        guard !urls.isEmpty else { return }
        var contentIds: [Int] = []
        var fileIds: [Int] = []
        for item in contents.value {
            guard case .photo(let id, let files) = item else { continue }
            let selectedFiles = files.filter { urls.contains($0.url) }
            guard !selectedFiles.isEmpty else { continue }
            contentIds.append(id)
            fileIds.append(contentsOf: selectedFiles.compactMap { $0.id })
        }
        guard !contentIds.isEmpty else { return }
        Task { [weak self] in
            guard let self else { return }
            do {
                try await capsuleContentUseCase.delete(contentIds: contentIds, fileIds: fileIds)
                await MainActor.run {
                    let remaining = self.contents.value.compactMap { item -> CapsuleContent? in
                        guard case .photo(let id, let files) = item else { return item }
                        let keptFiles = files.filter { !urls.contains($0.url) }
                        guard !keptFiles.isEmpty else { return nil }
                        return .photo(id: id, files: keptFiles)
                    }
                    self.contents.accept(remaining)
                }
            } catch {
                await MainActor.run {
                    self.errorMessage.accept(Self.message(for: error, fallback: "사진 삭제에 실패했습니다."))
                }
            }
        }
    }
}

// MARK: - Error Message

extension MyTicketMessagesViewModel {
    private static func serverErrorMessage(for error: Error) -> String? {
        guard error is any DomainError, let localizedError = error as? LocalizedError else { return nil }
        return localizedError.errorDescription
    }

    private static func message(for error: Error, fallback: String) -> String {
        return serverErrorMessage(for: error) ?? fallback
    }
}
