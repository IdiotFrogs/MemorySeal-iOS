import UIKit
import SnapKit
import RxSwift
import RxCocoa

import DesignSystem

public final class MemoryMessagesViewController: UIViewController {

    // MARK: - Properties

    private static let feedPagingThreshold: CGFloat = 200
    private static let userListPagingThreshold: CGFloat = 80

    private let viewModel: MemoryMessagesViewModel
    private let disposeBag: DisposeBag = DisposeBag()
    private let rxViewDidLoad: PublishRelay<Void> = .init()
    private let retryDidTap: PublishRelay<Void> = .init()
    private let feedDidReachBottom: PublishRelay<Void> = .init()
    private let userListDidReachEnd: PublishRelay<Void> = .init()
    private let userDidSelect: PublishRelay<Int> = .init()

    private var groups: [MemoryGroup] = []
    private var didLoadOnce: Bool = false
    private var loadingView: BasicLoadingView?

    // MARK: - UI

    private let headerContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        return view
    }()

    private let navigationView: MemorySealNavigationView = {
        let view = MemorySealNavigationView()
        view.setTitle("추억 메시지")
        view.setTitleFont(MemoryMessageMetrics.titleFont)
        return view
    }()

    private let profileBarView: MemoryProfileBarView = MemoryProfileBarView()

    private let headerSeparatorView: UIView = {
        let view = UIView()
        view.backgroundColor = MemoryMessageMetrics.headerBorderColor
        return view
    }()

    private lazy var tableView: UITableView = {
        let view = UITableView(frame: .zero, style: .plain)
        view.backgroundColor = .white
        view.separatorStyle = .none
        view.showsVerticalScrollIndicator = false
        view.estimatedRowHeight = 200
        view.rowHeight = UITableView.automaticDimension
        view.contentInsetAdjustmentBehavior = .never
        view.contentInset = UIEdgeInsets(
            top: MemoryMessageMetrics.feedTopInset,
            left: 0,
            bottom: MemoryMessageMetrics.feedBottomInset,
            right: 0
        )
        view.register(MemoryGroupCell.self, forCellReuseIdentifier: MemoryGroupCell.identifier)
        view.dataSource = self
        view.delegate = self
        return view
    }()

    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "아직 도착한 추억 메시지가 없어요"
        label.font = DesignSystemFontFamily.Pretendard.regular.font(size: 16)
        label.textColor = DesignSystemAsset.ColorAssests.grey3.color
        label.textAlignment = .center
        label.isHidden = true
        return label
    }()

    private let errorStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.isHidden = true
        return stack
    }()

    private let errorLabel: UILabel = {
        let label = UILabel()
        label.text = "추억 메시지를 불러오지 못했어요"
        label.font = DesignSystemFontFamily.Pretendard.regular.font(size: 16)
        label.textColor = DesignSystemAsset.ColorAssests.grey4.color
        label.textAlignment = .center
        return label
    }()

    private let retryButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("다시 시도", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = DesignSystemFontFamily.Pretendard.bold.font(size: 16)
        button.backgroundColor = DesignSystemAsset.ColorAssests.primaryNormal.color
        button.layer.cornerRadius = 12
        button.contentEdgeInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
        return button
    }()

    // MARK: - Init

    public init(with viewModel: MemoryMessagesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        navigationController?.navigationBar.isHidden = true
        setInitialValues()
        addSubviews()
        setLayout()
        bindViewModel()
        rxViewDidLoad.accept(())
    }
}

// MARK: - Setup

extension MemoryMessagesViewController {
    private func setInitialValues() {
        profileBarView.onSelect = { [weak self] index in
            self?.userDidSelect.accept(index)
        }
        profileBarView.onReachEnd = { [weak self] in
            self?.userListDidReachEnd.accept(())
        }
    }

    private func addSubviews() {
        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)
        view.addSubview(errorStackView)
        errorStackView.addArrangedSubview(errorLabel)
        errorStackView.addArrangedSubview(retryButton)
        view.addSubview(headerContainerView)
        headerContainerView.addSubview(navigationView)
        headerContainerView.addSubview(profileBarView)
        headerContainerView.addSubview(headerSeparatorView)
    }

    private func setLayout() {
        headerContainerView.snp.makeConstraints {
            $0.top.leading.trailing.equalToSuperview()
        }
        navigationView.snp.makeConstraints {
            $0.top.equalTo(view.safeAreaLayoutGuide)
            $0.leading.trailing.equalToSuperview()
            $0.height.equalTo(MemoryMessageMetrics.navigationBarHeight)
        }
        profileBarView.snp.makeConstraints {
            $0.top.equalTo(navigationView.snp.bottom).offset(MemoryMessageMetrics.headerStackSpacing)
            $0.leading.trailing.equalToSuperview()
            $0.height.equalTo(MemoryMessageMetrics.focusedRingSize + MemoryMessageMetrics.profileItemSpacing + 16)
        }
        headerSeparatorView.snp.makeConstraints {
            $0.top.equalTo(profileBarView.snp.bottom).offset(MemoryMessageMetrics.headerBottomPadding)
            $0.leading.trailing.equalToSuperview()
            $0.height.equalTo(1)
            $0.bottom.equalToSuperview()
        }
        tableView.snp.makeConstraints {
            $0.top.equalTo(headerContainerView.snp.bottom)
            $0.leading.trailing.equalToSuperview()
            $0.bottom.equalToSuperview()
        }
        emptyStateLabel.snp.makeConstraints {
            $0.center.equalTo(tableView)
            $0.leading.trailing.equalToSuperview().inset(20)
        }
        errorStackView.snp.makeConstraints {
            $0.center.equalTo(tableView)
            $0.leading.greaterThanOrEqualToSuperview().offset(20)
            $0.trailing.lessThanOrEqualToSuperview().inset(20)
        }
    }

    private func bindViewModel() {
        retryButton.rx.tap
            .bind(to: retryDidTap)
            .disposed(by: disposeBag)

        let input = MemoryMessagesViewModel.Input(
            rxViewDidLoad: rxViewDidLoad,
            retryDidTap: retryDidTap,
            backButtonDidTap: navigationView.backButtonDidTap,
            feedDidReachBottom: feedDidReachBottom,
            userListDidReachEnd: userListDidReachEnd,
            userDidSelect: userDidSelect
        )
        let output = viewModel.transform(input)

        output.participants
            .drive(with: self) { (self, participants) in
                self.profileBarView.configure(participants: participants)
            }
            .disposed(by: disposeBag)

        output.selectedIndex
            .drive(with: self) { (self, index) in
                self.profileBarView.setSelectedIndex(index, animated: true)
            }
            .disposed(by: disposeBag)

        output.conversations
            .drive(with: self) { (self, conversations) in
                self.apply(conversations: conversations)
            }
            .disposed(by: disposeBag)

        output.isLoading
            .drive(with: self) { (self, isLoading) in
                self.setLoading(isLoading)
            }
            .disposed(by: disposeBag)

        output.showError
            .emit(with: self) { (self, _) in
                self.showErrorState()
            }
            .disposed(by: disposeBag)
    }
}

// MARK: - Data

extension MemoryMessagesViewController {
    private func apply(conversations: [MemoryConversation]) {
        errorStackView.isHidden = true
        groups = conversations.map { Self.makeGroup(from: $0) }
        tableView.reloadData()
        updateEmptyState()
    }

    private func setLoading(_ isLoading: Bool) {
        if isLoading {
            errorStackView.isHidden = true
            emptyStateLabel.isHidden = true
            if loadingView == nil {
                loadingView = BasicLoadingView.show(on: view)
            }
        } else {
            loadingView?.hide()
            loadingView = nil
            didLoadOnce = true
            updateEmptyState()
        }
    }

    private func showErrorState() {
        didLoadOnce = true
        emptyStateLabel.isHidden = true
        errorStackView.isHidden = false
    }

    private func updateEmptyState() {
        emptyStateLabel.isHidden = !(didLoadOnce && groups.isEmpty && errorStackView.isHidden)
    }

    private static func makeGroup(from conversation: MemoryConversation) -> MemoryGroup {
        MemoryGroup(
            participant: conversation.participant,
            isMine: conversation.isMine,
            contents: conversation.messages.map { $0.content }
        )
    }
}

// MARK: - UITableViewDataSource

extension MemoryMessagesViewController: UITableViewDataSource {
    public func numberOfSections(in tableView: UITableView) -> Int {
        groups.count
    }

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        1
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: MemoryGroupCell.identifier,
            for: indexPath
        ) as? MemoryGroupCell ?? MemoryGroupCell()
        let group = groups[indexPath.section]
        cell.configure(group: group)
        cell.onPhotoTap = { [weak self] imageUrls, index, source in
            self?.showPhotoDetail(
                imageUrls: imageUrls,
                startIndex: index,
                ownerNickname: group.participant.name,
                transitionSource: source
            )
        }
        return cell
    }

    private func showPhotoDetail(
        imageUrls: [String],
        startIndex: Int,
        ownerNickname: String,
        transitionSource: PhotoDetailTransitionSource
    ) {
        guard !imageUrls.isEmpty else { return }

        let viewController = PhotoDetailViewController(
            imageUrls: imageUrls,
            startIndex: startIndex,
            ownerNickname: ownerNickname,
            transitionSource: transitionSource
        )
        present(viewController, animated: true)
    }
}

// MARK: - UITableViewDelegate

extension MemoryMessagesViewController: UITableViewDelegate {
    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView === tableView else { return }

        let distanceToBottom = scrollView.contentSize.height
            - scrollView.contentOffset.y
            - scrollView.bounds.height

        guard scrollView.contentSize.height > 0,
              distanceToBottom < Self.feedPagingThreshold
        else {
            return
        }

        feedDidReachBottom.accept(())
    }
}
