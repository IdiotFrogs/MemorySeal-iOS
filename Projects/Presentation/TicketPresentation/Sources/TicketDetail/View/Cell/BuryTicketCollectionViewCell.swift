//
//  BuryTicketCollectionViewCell.swift
//  TicketPresentation
//
//  Created by 선민재 on 5/12/26.
//  Copyright © 2026 MemorySeal. All rights reserved.
//

import UIKit
import SnapKit
import RxSwift
import RxCocoa

import DesignSystem

final class BuryTicketCollectionViewCell: UICollectionViewCell {
    var disposeBag = DisposeBag()

    private enum Layout {
        static let topInset: CGFloat = 1
        static let horizontalInset: CGFloat = 20
        static let illustrationLeading: CGFloat = 20
        static let illustrationSize: CGSize = CGSize(width: 100, height: 100)
        static let illustrationToText: CGFloat = 12
        static let titleToDescription: CGFloat = 4
        static let textToButton: CGFloat = 12
        static let buttonHeight: CGFloat = 32
        static let buttonHorizontalPadding: CGFloat = 12
        static let illustrationToSeparator: CGFloat = 30
        static let separatorBottomInset: CGFloat = 24
        static let descriptionLineHeight: CGFloat = 18
    }

    private let illustrationImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = DesignSystemAsset.ImageAssets.buryCapsuleIllust.image
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "캡슐 묻기"
        label.textColor = DesignSystemAsset.ColorAssests.grey5.color
        label.font = DesignSystemFontFamily.Pretendard.bold.font(size: 14)
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.minimumLineHeight = Layout.descriptionLineHeight
        paragraphStyle.maximumLineHeight = Layout.descriptionLineHeight
        label.attributedText = NSAttributedString(
            string: "캡슐 묻기를 하면 그뒤론 편지를\n추가 및 수정 할 수 없어요.",
            attributes: [
                .font: DesignSystemFontFamily.Pretendard.regular.font(size: 12),
                .foregroundColor: DesignSystemAsset.ColorAssests.grey3.color,
                .paragraphStyle: paragraphStyle
            ]
        )
        label.numberOfLines = 0
        return label
    }()

    private let textStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = Layout.titleToDescription
        stack.alignment = .leading
        return stack
    }()

    let buryButton: UIButton = {
        let button = UIButton()
        button.setTitle("묻기", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = DesignSystemFontFamily.Pretendard.bold.font(size: 14)
        button.backgroundColor = DesignSystemAsset.ColorAssests.grey5.color
        button.layer.cornerRadius = 8
        button.contentEdgeInsets = UIEdgeInsets(
            top: 0,
            left: Layout.buttonHorizontalPadding,
            bottom: 0,
            right: Layout.buttonHorizontalPadding
        )
        return button
    }()

    private let dashedSeparator: DashedSeparatorView = {
        let view = DashedSeparatorView()
        return view
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = .white

        self.addSubviews()
        self.setLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        self.disposeBag = DisposeBag()
    }
}

extension BuryTicketCollectionViewCell {
    private func addSubviews() {
        addSubview(illustrationImageView)
        textStackView.addArrangedSubview(titleLabel)
        textStackView.addArrangedSubview(descriptionLabel)
        addSubview(textStackView)
        addSubview(buryButton)
        addSubview(dashedSeparator)
    }

    private func setLayout() {
        illustrationImageView.snp.makeConstraints {
            $0.top.equalToSuperview().offset(Layout.topInset)
            $0.leading.equalToSuperview().offset(Layout.illustrationLeading)
            $0.size.equalTo(Layout.illustrationSize)
        }

        buryButton.snp.makeConstraints {
            $0.centerY.equalTo(illustrationImageView)
            $0.trailing.equalToSuperview().inset(Layout.horizontalInset)
            $0.height.equalTo(Layout.buttonHeight)
        }
        buryButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        buryButton.setContentHuggingPriority(.required, for: .horizontal)

        textStackView.snp.makeConstraints {
            $0.centerY.equalTo(illustrationImageView)
            $0.leading.equalTo(illustrationImageView.snp.trailing).offset(Layout.illustrationToText)
            $0.trailing.lessThanOrEqualTo(buryButton.snp.leading).offset(-Layout.textToButton)
        }

        dashedSeparator.snp.makeConstraints {
            $0.top.equalTo(illustrationImageView.snp.bottom).offset(Layout.illustrationToSeparator)
            $0.leading.trailing.equalToSuperview().inset(Layout.horizontalInset)
            $0.height.equalTo(2)
            $0.bottom.equalToSuperview().inset(Layout.separatorBottomInset)
        }
    }
}
