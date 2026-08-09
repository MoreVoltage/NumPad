//
//  StudioTabBarController.swift
//  NumPad
//

import UIKit
import SwiftRater

/// The compact-width Keyboard Studio information architecture. Every visible destination is
/// navigation-wrapped so legacy deep links can continue to push from the selected tab.
final class StudioTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        // The shell lives inside the storyboard's outer InteractiveNavigationController, whose bar
        // `ViewController` hides. The swizzled `viewWillAppear` runs for descendants *after* their
        // parent, so any descendant left at the `false` default re-shows that outer bar — stacking it
        // above each tab's own bar and doubling every Studio header. Opting in keeps it hidden.
        interactiveNavigationBarHidden = true
        tabBar.accessibilityIdentifier = "studio.tab-bar"
        tabBar.tintColor = StudioTheme.standard.accentFilled
        tabBar.backgroundColor = StudioTheme.standard.surfaceElevated
    }

    /// Live Studio root after the 2026-07-29 migration. The only other `SwiftRater.check()`
    /// call site is orphaned `HomeViewController` — without this, the automatic prompt never runs.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        SwiftRater.check()
    }
}
