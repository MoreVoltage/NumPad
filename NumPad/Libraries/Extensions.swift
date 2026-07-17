//
//  Extensions.swift
//  NumPad
//
//  Created by Lasha Efremidze on 2/19/17.
//  Copyright © 2017 MoreVoltage. All rights reserved.
//

import UIKit
import TextAttributes

enum AppStoryboard: String {
    case Main
    
    var instance: UIStoryboard {
        return UIStoryboard(name: rawValue, bundle: .main)
    }
    
    func viewController<T: UIViewController>(of type: T.Type) -> T {
        return instance.instantiateViewController(withIdentifier: type.storyboardId) as! T
    }
}

extension UIViewController {
    class var storyboardId: String {
        return "\(self)"
    }
    
    static func instantiate(from appStoryboard: AppStoryboard = .Main) -> Self {
        return appStoryboard.viewController(of: self)
    }
    
    func add(_ child: UIViewController) {
        addChild(child)
        view.addSubview(child.view)
        child.didMove(toParent: self)
    }
}

// MARK: -

extension Bundle {
    var version: String? {
        return infoDictionary?["CFBundleShortVersionString"] as? String
    }
    var build: String? {
        return infoDictionary?["CFBundleVersion"] as? String
    }
    var bundleName: String? {
        return infoDictionary?[kCFBundleNameKey as String] as? String
    }
}

// MARK: -

extension UIFont {
    static var body: UIFont {
        return preferredFont(for: .body)
    }
    static func preferredFont(for style: TextStyle, weight: Weight = .regular) -> UIFont {
        let metrics = UIFontMetrics(forTextStyle: style)
        let desc = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
        let font = UIFont.systemFont(ofSize: desc.pointSize, weight: weight)
        return metrics.scaledFont(for: font)
    }
}

// MARK: -

extension String {
    
    func bold(_ strings: String..., color: UIColor, font: UIFont) -> NSAttributedString {
        let attributes = TextAttributes().foregroundColor(color).font(font)
        let text = NSMutableAttributedString(string: self)
        for string in strings {
            text.addAttributes(attributes, string: string)
        }
        return text
    }
    
}

extension NSMutableAttributedString {
    
    func addAttributes(_ attributes: TextAttributes, string: String) {
        let range = (self.string as NSString).range(of: string)
        addAttributes(attributes, range: range)
    }
    
}

// MARK: -

extension URL {
    static var keyboard: URL? {
        return URL(string: UIApplication.openSettingsURLString)
    }
}

// MARK: -

extension String {
    // Instructions
    static let instructions = NSLocalizedString("Instructions", comment: "")
    static let instructionsTitle = NSLocalizedString("Enable Keyboard", comment: "")
    static let instructionsItem1 = String(format: NSLocalizedString("Open Settings and go to %@", comment: ""), bundleName)
    static let instructionsItem2 = NSLocalizedString("Tap Keyboards", comment: "")
    static let instructionsItem3 = String(format: NSLocalizedString("Turn on %@", comment: ""), bundleName)
    
    static let instructionsHeader = String(format: NSLocalizedString("Almost done! Turn on the %@ Keyboard by going to Settings and following the steps below.", comment: ""), bundleName)
    static let instructionsFooter = NSLocalizedString("Enable Full Access for click sounds. Nothing you type is tracked.", comment: "")
    static let goToSettings = NSLocalizedString("Go to Settings", comment: "")
    static let settings = NSLocalizedString("Settings", comment: "")
    static let keyboards = NSLocalizedString("Keyboards", comment: "")
    static let bundleKeyboard = String(format: NSLocalizedString("%@ Keyboard", comment: ""), bundleName)
    static let fullAccess = NSLocalizedString("Full Access", comment: "")
    static let nothingTracked = NSLocalizedString("Nothing you type is tracked", comment: "")
    
    // Home
    static let enableKeyboard = NSLocalizedString("Enable Keyboard", comment: "")
    static let theme = NSLocalizedString("Theme", comment: "")
    static let reversed = NSLocalizedString("Reversed", comment: "")
    static let rounded = NSLocalizedString("Rounded", comment: "")
    static let grid = NSLocalizedString("Grid", comment: "")
    static let mathPack = NSLocalizedString("Math Pack", comment: "")
    static let rateMe = NSLocalizedString("Rate Me", comment: "")
    
    // Theme
    static let automaticDarkMode = NSLocalizedString("Automatic Dark Mode", comment: "")
    
    // Common
    static let bundleName = Bundle.main.bundleName ?? "NumPad"
}

// MARK: -

func configure<T>(_ object: T, using closure: (inout T) -> Void) -> T {
    var object = object
    closure(&object)
    return object
}

// MARK: - Free-pack claim UI (shared by every claim surface: Packs, Store, onboarding step 2)

/// Single home for the claim confirmation: the policy copy, the claim mutation + analytics, and
/// the failure alert live here so the surfaces can never drift (a third surface arrives with
/// onboarding step 2 — see docs/plans/2026-07-16-onboarding-spectacle-plan.md §4.2).
enum FreePackClaimUI {

    /// Builds the confirm alert for claiming `pack`. `source` names the surface ("packs" /
    /// "store" / "onboarding"); `entry` optionally carries the presenting screen's own funnel
    /// attribution (the Store's home/key_lock/pack_picker source). `secondaryTitle`/-`Handler`
    /// is the surface-specific alternative (View in Store, Buy $X.XX); `onClaimed` runs only
    /// after a successful claim. Logs `free_pack_offer_shown` at build time — the alert
    /// intercepts taps that previously fed the locked-tap store funnel, so its exposure and
    /// implicit decline rate must stay measurable.
    static func claimAlert(for pack: KeyboardType, source: String, entry: String? = nil,
                           presenter: UIViewController,
                           secondaryTitle: String, secondaryHandler: @escaping () -> Void,
                           onClaimed: @escaping () -> Void) -> UIAlertController {
        var attributes: [String: Any] = ["pack": pack.rawValue, "source": source]
        if let entry = entry { attributes["entry"] = entry }
        Analytics.logEvent(name: "free_pack_offer_shown", attributes: attributes)

        let alert = UIAlertController(
            title: String(format: NSLocalizedString("Claim %@ as your free pack?", comment: "Free-pack claim alert title; placeholder is the pack name"), pack.name),
            message: NSLocalizedString("One pack is on us — yours to keep, forever. Want more later? Buy any pack anytime, or go Pro once for every current and future pack plus the fully customizable keyboard.", comment: "Free-pack claim alert message: the claim is permanent, and more packs are always purchasable à la carte or via Pro"),
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("Claim Free", comment: "Free-pack claim alert confirm button"), style: .default) { [weak presenter] _ in
            guard Monetization.claimFreePack(pack) else {
                // The one-shot claim was consumed by another surface (stale UI, iPad multi-scene).
                let error = UIAlertController(title: nil,
                                              message: NSLocalizedString("This offer is no longer available.", comment: "Free-pack claim failure alert message shown when the one-time claim was already used"),
                                              preferredStyle: .alert)
                error.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: "Generic alert confirmation button"), style: .default))
                presenter?.present(error, animated: true)
                return
            }
            Analytics.logEvent(name: "free_pack_claimed", attributes: attributes)
            onClaimed()
        })
        alert.addAction(UIAlertAction(title: secondaryTitle, style: .default) { _ in secondaryHandler() })
        alert.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: "Generic alert cancel button"), style: .cancel))
        return alert
    }
}
