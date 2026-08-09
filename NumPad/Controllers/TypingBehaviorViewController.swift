//
//  TypingBehaviorViewController.swift
//  NumPad
//

import UIKit

/// Calculator and pack behaviour, reached from Advanced.
///
/// NP-UX-B1/B3: Studio chrome, one honest description per toggle, and the three controls Size &
/// Feel already owns (Vibration, Key sounds, Cursor controls) are gone from here — they wrote the
/// same defaults keys, so the page offered a second switch for a setting that already had one.
final class TypingBehaviorViewController: StudioScreenViewController {

    private var syncRow: StudioRowView?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Typing & Behavior", comment: "Typing behavior screen title")
        view.accessibilityIdentifier = "typing-behavior"

        addSection(
            title: NSLocalizedString("BEHAVIOR", comment: "Typing behavior section header"),
            rows: BehaviorSetting.typingBehaviorRows.map(makeRow),
            footnote: NSLocalizedString(
                "Vibration, key sounds and cursor controls live in Keyboard ▸ Size & feel.",
                comment: "Points at the screen that owns the body-feedback settings"
            )
        )

        let sync = makeSyncRow()
        syncRow = sync
        addSection(title: NSLocalizedString("SYNC", comment: "Typing behavior sync section header"), rows: [sync])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshSyncRow()
    }

    private func makeRow(for setting: BehaviorSetting) -> StudioRowView {
        let row = StudioRowView(
            title: setting.title,
            subtitle: setting.subtitle,
            symbolName: setting.symbolName,
            accessory: .toggle(isOn: setting.isOn) { setting.set($0) },
            palette: palette
        )
        row.accessibilityIdentifier = "typing-behavior.\(setting.rawValue)"
        return row
    }

    private func makeSyncRow() -> StudioRowView {
        let title = NSLocalizedString("iCloud Sync", comment: "Toggle for syncing packs, snippets and layouts across devices")
        let subtitle = NSLocalizedString(
            "Keep your packs, snippets and layouts the same on every device signed in to your iCloud account.",
            comment: "iCloud Sync description"
        )
        guard Monetization.isProEntitled else {
            let locked = StudioRowView(
                title: title,
                subtitle: subtitle,
                symbolName: "icloud",
                accessory: .locked(NSLocalizedString("Pro", comment: "Locked iCloud Sync row")),
                palette: palette
            )
            locked.accessibilityIdentifier = "typing-behavior.icloud-sync"
            locked.onTap = { [weak self] in
                guard let self else { return }
                let store = StoreViewController()
                store.source = "typing_behavior_icloud"
                self.show(store, sender: self)
            }
            return locked
        }
        let row = StudioRowView(
            title: title,
            subtitle: subtitle,
            symbolName: "icloud",
            accessory: .toggle(isOn: UserPrefs.iCloudSyncEnabled) { isOn in
                UserPrefs.iCloudSyncEnabled = isOn
                if isOn { CloudSync.start() }
                SettingsSync.post()
            },
            palette: palette
        )
        row.accessibilityIdentifier = "typing-behavior.icloud-sync"
        return row
    }

    /// Entitlement can change while this screen is on the stack (the locked row pushes the Store),
    /// so the sync row is rebuilt on every appearance rather than only at load.
    private func refreshSyncRow() {
        guard let existing = syncRow, let container = existing.superview as? UIStackView else { return }
        let replacement = makeSyncRow()
        let index = container.arrangedSubviews.firstIndex(of: existing)
        container.removeArrangedSubview(existing)
        existing.removeFromSuperview()
        if let index {
            container.insertArrangedSubview(replacement, at: index)
        } else {
            container.addArrangedSubview(replacement)
        }
        syncRow = replacement
    }
}
