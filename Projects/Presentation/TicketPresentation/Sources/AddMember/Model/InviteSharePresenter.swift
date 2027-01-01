//
//  InviteSharePresenter.swift
//  TicketPresentation
//
//  Created by 선민재 on 12/31/26.
//  Copyright © 2026 MemorySeal. All rights reserved.
//

import UIKit
import Kingfisher

extension UIViewController {
    func presentInviteShareSheet(with content: InviteShareContent, sourceView: UIView) {
        guard let thumbnailUrl = content.thumbnailUrl else {
            presentInviteActivityViewController(with: content, thumbnail: nil, sourceView: sourceView)
            return
        }

        KingfisherManager.shared.retrieveImage(with: thumbnailUrl) { [weak self] result in
            self?.presentInviteActivityViewController(
                with: content,
                thumbnail: try? result.get().image,
                sourceView: sourceView
            )
        }
    }

    private func presentInviteActivityViewController(
        with content: InviteShareContent,
        thumbnail: UIImage?,
        sourceView: UIView
    ) {
        let itemSource = InviteShareItemSource(content: content, thumbnail: thumbnail)
        let activityViewController = UIActivityViewController(
            activityItems: [itemSource],
            applicationActivities: nil
        )
        if traitCollection.userInterfaceIdiom == .pad {
            activityViewController.popoverPresentationController?.sourceView = sourceView
            activityViewController.popoverPresentationController?.sourceRect = sourceView.bounds
        }

        present(activityViewController, animated: true)
    }
}
