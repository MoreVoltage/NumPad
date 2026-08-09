//
//  PrivacyViewController.swift
//  NumPad
//
//  Created by AI Assistant on 2025-08-10.
//

import UIKit

/// Privacy & Full Access explainer, reached from Help and from Advanced.
///
/// NP-UX-B1 moved this screen onto the Studio chrome. **Every claim string below is byte-identical
/// to the grouped-table version it replaced** — the wording is frozen until the owner approves the
/// consolidation Nectar drafted (residual P2). Only the presentation changed.
final class PrivacyViewController: StudioScreenViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Privacy & Full Access", comment: "Privacy screen title")
        view.accessibilityIdentifier = "privacy"

        let summary = StudioRowView(
            title: NSLocalizedString("We do not log keystrokes", comment: ""),
            subtitle: NSLocalizedString("NumPad never records or transmits what you type. Usage analytics are anonymous and never include typed content.", comment: ""),
            symbolName: "hand.raised",
            accessory: .none,
            palette: palette
        )
        summary.accessibilityIdentifier = "privacy.summary"

        let data = StudioRowView(
            title: NSLocalizedString("What Full Access enables", comment: ""),
            subtitle: NSLocalizedString("Haptics, key click sounds, and on‑device clipboard history. Clipboard history is stored only on this device and is cleared automatically.", comment: ""),
            symbolName: "square.grid.2x2",
            accessory: .none,
            palette: palette
        )
        data.accessibilityIdentifier = "privacy.data"

        let access = StudioRowView(
            title: NSLocalizedString("Why iOS shows a warning", comment: ""),
            subtitle: NSLocalizedString("iOS shows a generic message for all third‑party keyboards.", comment: ""),
            symbolName: "exclamationmark.triangle",
            accessory: .none,
            palette: palette
        )
        access.accessibilityIdentifier = "privacy.access"

        let links = StudioRowView(
            title: NSLocalizedString("Privacy Policy and Support", comment: ""),
            subtitle: NSLocalizedString("Open our policy and contact support in Safari.", comment: ""),
            symbolName: "doc.text",
            accessory: .disclosure,
            palette: palette
        )
        links.accessibilityIdentifier = "privacy.links"
        links.onTap = { [weak self] in self?.presentLinkChooser(from: links) }

        addSection(
            title: NSLocalizedString("YOUR PRIVACY", comment: "Privacy screen section label"),
            rows: [summary, data, access]
        )
        addSection(
            title: NSLocalizedString("MORE", comment: "Privacy screen section label"),
            rows: [links]
        )
    }

    private func presentLinkChooser(from source: UIView) {
        guard let policy = URL(string: "https://morevoltage.com/numpad/privacy"),
              let support = URL(string: "https://morevoltage.com/numpad/support") else { return }
        let alert = UIAlertController(
            title: NSLocalizedString("Open Link", comment: ""),
            message: nil,
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(title: NSLocalizedString("Privacy Policy", comment: ""), style: .default) { _ in
            UIApplication.shared.open(policy)
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("Support", comment: ""), style: .default) { _ in
            UIApplication.shared.open(support)
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = source
            popover.sourceRect = source.bounds
        }
        present(alert, animated: true)
    }
}
