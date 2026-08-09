//
//  FeaturesGuideViewController.swift
//  NumPad
//

import UIKit

/// In-app "Features & Guide" — a static reference covering setup, packs, overlays and gestures,
/// the customizable keyboard, and Pro. Purely informational apart from the Pro row.
///
/// NP-UX-B1 moved it onto the Studio chrome. Every title, detail and footer string below is
/// unchanged from the grouped-table version — only the presentation differs.
final class FeaturesGuideViewController: StudioScreenViewController {

    private struct Item { let title: String; let detail: String }
    private struct Section {
        let header: String
        let footer: String?
        let items: [Item]
        let isProSection: Bool

        init(header: String, footer: String?, items: [Item], isProSection: Bool = false) {
            self.header = header
            self.footer = footer
            self.items = items
            self.isProSection = isProSection
        }
    }

    private let sections: [Section] = [
        Section(header: NSLocalizedString("Getting Started", comment: "Guide section header"),
                footer: NSLocalizedString("Full Access enables clipboard history, haptics and key sounds. NumPad never logs or transmits what you type.", comment: "Guide section footer"),
                items: [
                    Item(title: NSLocalizedString("Enable the keyboard", comment: "Guide item title"),
                         detail: NSLocalizedString("Settings ▸ General ▸ Keyboard ▸ Keyboards ▸ Add New Keyboard ▸ NumPad, then turn on Full Access.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Switch to NumPad", comment: "Guide item title"),
                         detail: NSLocalizedString("Tap and hold the 🌐 globe key on any keyboard and choose NumPad.", comment: "Guide item detail")),
                ]),
        Section(header: NSLocalizedString("Packs", comment: "Guide section header"),
                footer: NSLocalizedString("Pick a pack in Keyboard Packs — its extra row appears above the numbers.", comment: "Guide section footer"),
                items: [
                    Item(title: NSLocalizedString("Math", comment: "Guide item title"),
                         detail: NSLocalizedString("One-tap operators for everyday arithmetic.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Symbols & Science", comment: "Guide item title"),
                         detail: NSLocalizedString("Common symbols alongside scientific constants and operators.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Finance", comment: "Guide item title"),
                         detail: NSLocalizedString("Currency symbols and finance keys.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Programmer", comment: "Guide item title"),
                         detail: NSLocalizedString("Bitwise operators and hex and binary prefixes.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Date & Time", comment: "Guide item title"),
                         detail: NSLocalizedString("Insert today's date, the time, and more live values.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Units & Conversion", comment: "Guide item title"),
                         detail: NSLocalizedString("Length, mass, and temperature keys, plus a live offline converter.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Cooking & Baking", comment: "Guide item title"),
                         detail: NSLocalizedString("Cooking fractions and volume keys, plus a live cups-to-ml converter.", comment: "Guide item detail")),
                ]),
        Section(header: NSLocalizedString("Overlays & Gestures", comment: "Guide section header"), footer: nil,
                items: [
                    Item(title: NSLocalizedString("Long-press keys", comment: "Guide item title"),
                         detail: NSLocalizedString("Hold 0 for clipboard history, . for snippets, and % for the tax/tip calculator.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Calculator & result tape", comment: "Guide item title"),
                         detail: NSLocalizedString("Tap = to evaluate the expression you typed; long-press return to reuse a recent result.", comment: "Guide item detail")),
                    Item(title: NSLocalizedString("Move the cursor", comment: "Guide item title"),
                         detail: NSLocalizedString("Drag across the space bar to nudge the caret left or right.", comment: "Guide item detail")),
                ]),
        Section(header: NSLocalizedString("Siri & Shortcuts", comment: "Guide section header"), footer: nil,
                items: [
                    Item(title: NSLocalizedString("Talk to NumPad", comment: "Guide item title"),
                         detail: NSLocalizedString("Say “Convert with NumPad,” “Calculate with NumPad,” or “Tip with NumPad” to Siri, or find them in Spotlight and the Shortcuts app — no setup required.", comment: "Guide item detail")),
                ]),
        Section(header: NSLocalizedString("Customizable Keyboard", comment: "Guide section header"), footer: nil,
                items: [
                    Item(title: NSLocalizedString("Design your own keyboard", comment: "Guide item title"),
                         detail: NSLocalizedString("Add a top row and side columns around the number pad, type the keys you want, and choose left- or right-handed. Included with Pro.", comment: "Guide item detail")),
                ]),
        Section(header: NSLocalizedString("NumPad Pro", comment: "Guide section header"),
                footer: NSLocalizedString("One-time purchase — no subscription. Tap to view NumPad Pro.", comment: "Guide section footer"),
                items: [
                    Item(title: NSLocalizedString("Everything, forever", comment: "Guide item title"),
                         detail: NSLocalizedString("Unlocks every pack, the customizable keyboard, premium themes, iCloud sync, and all future packs.", comment: "Guide item detail")),
                ],
                isProSection: true),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Features & Guide", comment: "Features and guide screen navigation title")
        view.accessibilityIdentifier = "features-guide"

        for (index, section) in sections.enumerated() {
            let rows = section.items.map { item -> StudioRowView in
                let row = StudioRowView(
                    title: item.title,
                    subtitle: item.detail,
                    symbolName: nil,
                    accessory: section.isProSection ? .disclosure : .none,
                    palette: palette
                )
                if section.isProSection {
                    // The only actionable row in this static guide — jumps to the Store.
                    row.onTap = { [weak self] in self?.openStore() }
                }
                return row
            }
            addSection(title: section.header, rows: rows, footnote: section.footer)
            if index == 0 { rows.first?.accessibilityIdentifier = "features-guide.first-row" }
        }
    }

    private func openStore() {
        let store = StoreViewController()
        store.source = "features_guide"
        show(store, sender: self)
    }
}
