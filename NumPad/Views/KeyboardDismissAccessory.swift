//
//  KeyboardDismissAccessory.swift
//  NumPad
//

import UIKit

/// A "Done" bar installed above any in-app *test* field.
///
/// The try-it fields exist so people can exercise the NumPad keyboard without leaving the app.
/// A custom keyboard has no system dismiss affordance of its own, so without this bar the keyboard
/// covers the settings the person came to change and there is no way back — the field has to own
/// its own way out. Kept in one place so every test surface dismisses identically.
enum KeyboardDismissAccessory {

    /// Title shown on the dismiss control. Localized once, used by every test field.
    static var doneTitle: String {
        NSLocalizedString("Done", comment: "Dismisses the in-app test keyboard")
    }

    /// Builds a fresh toolbar that resigns `responder` when tapped.
    ///
    /// The responder is held weakly: the toolbar is owned by the field it dismisses, so a strong
    /// reference here would retain that field forever.
    static func makeToolbar(
        dismissing responder: UIResponder,
        identifier: String
    ) -> UIToolbar {
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let done = UIBarButtonItem(
            title: doneTitle,
            image: nil,
            primaryAction: UIAction { [weak responder] _ in
                responder?.resignFirstResponder()
            },
            menu: nil
        )
        done.style = .done
        done.accessibilityIdentifier = identifier
        done.accessibilityLabel = NSLocalizedString(
            "Hide keyboard",
            comment: "VoiceOver label for the control that dismisses the in-app test keyboard"
        )
        toolbar.items = [
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            done
        ]
        return toolbar
    }
}

extension UITextField {
    /// Installs the shared dismiss bar on an in-app test field.
    ///
    /// `identifier` is applied to the Done control so UI tests can assert the affordance exists on
    /// each surface rather than assuming one shared instance covers them all.
    func installKeyboardDismissAccessory(identifier: String) {
        inputAccessoryView = KeyboardDismissAccessory.makeToolbar(
            dismissing: self,
            identifier: identifier
        )
    }
}

extension UIView {
    /// Adds a background tap that ends editing, so the test keyboard also goes away when someone
    /// taps the page itself. Non-blocking: `cancelsTouchesInView` stays false so rows, tiles and
    /// toggles underneath keep receiving their own taps.
    func addEndEditingTapGesture() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(npEndEditingFromTap))
        tap.cancelsTouchesInView = false
        addGestureRecognizer(tap)
    }

    @objc func npEndEditingFromTap() {
        endEditing(true)
    }
}
