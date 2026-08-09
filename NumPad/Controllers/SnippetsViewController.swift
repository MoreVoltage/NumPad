//
//  SnippetsViewController.swift
//  NumPad
//
//  Created by AI Assistant on 2025-08-10.
//

import UIKit

/// Lists the user's snippets. The "+" button presents ``SnippetEditorViewController`` to compose
/// a new snippet; tapping a row presents the same editor pre-filled to edit that snippet.
///
/// NP-UX-B1 moved this onto the Studio chrome. Swipe-to-delete came from the grouped table and has
/// no equivalent in a card of rows, so deletion moved to a long-press context menu — the same
/// pattern Files and Photos use — with a confirmation. Every string is unchanged.
class SnippetsViewController: StudioScreenViewController {

    private var listCard: StudioCard?
    private var emptyLabel: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Snippets", comment: "Snippets screen navigation title")
        view.accessibilityIdentifier = "snippets"
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add, target: self, action: #selector(presentNewSnippet)
        )
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "snippets.add"

        contentStack.addArrangedSubview(makeFootnoteLabel(NSLocalizedString(
            "Snippets are reusable text you insert from the keyboard — long-press the . key. Tap a token to drop in a live value.",
            comment: "Snippets screen explainer describing what snippets are and how to use them"
        )))

        let card = StudioCard(palette: palette, surface: .elevated, elevation: .flat)
        card.contentSpacing = 0
        listCard = card
        contentStack.addArrangedSubview(card)

        let empty = makeFootnoteLabel(NSLocalizedString(
            "Tap + to create your first snippet.",
            comment: "Snippets screen footer prompting the user to add a snippet when the list is empty"
        ))
        empty.accessibilityIdentifier = "snippets.empty"
        emptyLabel = empty
        contentStack.addArrangedSubview(empty)

        renderRows()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        renderRows()
    }

    // MARK: - Rows

    private func renderRows() {
        guard let listCard else { return }
        listCard.removeAllArrangedSubviews()
        let snippets = SnippetsManager.shared.snippets
        emptyLabel?.isHidden = !snippets.isEmpty
        listCard.isHidden = snippets.isEmpty

        for (index, snippet) in snippets.enumerated() {
            let row = StudioRowView(
                title: snippet.title,
                subtitle: snippet.text,
                symbolName: "text.quote",
                accessory: .disclosure,
                palette: palette
            )
            row.accessibilityIdentifier = "snippets.row.\(index)"
            row.hint = NSLocalizedString(
                "Double-tap to edit. Long-press to delete.",
                comment: "Snippets row accessibility hint"
            )
            row.onTap = { [weak self] in self?.presentEditor(editing: snippet, originalIndex: index) }
            row.addInteraction(UIContextMenuInteraction(delegate: self))
            listCard.addArrangedSubview(row)
            if index < snippets.count - 1 { listCard.addArrangedSubview(listCard.makeDivider()) }
        }
    }

    private func index(of row: UIView) -> Int? {
        guard let identifier = row.accessibilityIdentifier,
              identifier.hasPrefix("snippets.row.") else { return nil }
        return Int(identifier.dropFirst("snippets.row.".count))
    }

    // MARK: - Editor presentation

    @objc private func presentNewSnippet() {
        presentEditor(editing: nil, originalIndex: nil)
    }

    /// Presents the snippet editor. When `originalIndex` is non-nil we are editing the snippet at
    /// that row: on save we remove the original first, then add the edited copy, so an edit never
    /// leaves a duplicate (works whether or not the title changed).
    private func presentEditor(editing snippet: Snippet?, originalIndex: Int?) {
        let editor = SnippetEditorViewController(editing: snippet) { [weak self] edited in
            guard let self = self else { return }
            if let index = originalIndex {
                SnippetsManager.shared.remove(at: index)
            }
            SnippetsManager.shared.add(edited)
            self.renderRows()
        }
        present(editor.wrappedForPresentation(), animated: true)
    }

    private func confirmDelete(at index: Int) {
        let snippets = SnippetsManager.shared.snippets
        guard snippets.indices.contains(index) else { return }
        let alert = UIAlertController(
            title: snippets[index].title,
            message: nil,
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("Delete", comment: "Deletes a snippet"),
            style: .destructive
        ) { [weak self] _ in
            SnippetsManager.shared.remove(at: index)
            self?.renderRows()
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
        }
        present(alert, animated: true)
    }
}

// MARK: - UIContextMenuInteractionDelegate

extension SnippetsViewController: UIContextMenuInteractionDelegate {
    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        configurationForMenuAtLocation location: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard let row = interaction.view, let index = index(of: row) else { return nil }
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
            UIMenu(children: [
                UIAction(
                    title: NSLocalizedString("Delete", comment: "Deletes a snippet"),
                    image: UIImage(systemName: "trash"),
                    attributes: .destructive
                ) { _ in self?.confirmDelete(at: index) }
            ])
        }
    }
}
