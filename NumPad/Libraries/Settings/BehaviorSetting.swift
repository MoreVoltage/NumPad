//
//  BehaviorSetting.swift
//  NumPad
//

import Foundation

/// Canonical catalog of operational behavior toggles that live outside the store.
enum BehaviorSetting: String, CaseIterable {
    case haptics
    case keyClickSound
    case repurposeNextKey
    case inlineCalculator
    case liveMathPreview
    case cursorControls
    case smartPackDefaulting
    case resultTape

    var title: String {
        switch self {
        case .haptics:
            return NSLocalizedString("Haptics", comment: "Toggle for haptic feedback")
        case .keyClickSound:
            return NSLocalizedString("Key Click Sound", comment: "Toggle for key click sound")
        case .repurposeNextKey:
            return NSLocalizedString("Repurpose Next Key", comment: "Toggle to repurpose the next keyboard key")
        case .inlineCalculator:
            return NSLocalizedString("Inline Calculator", comment: "Toggle for evaluating = expressions")
        case .liveMathPreview:
            return NSLocalizedString("Live Math Preview", comment: "Toggle for the compute-as-you-type result chip")
        case .cursorControls:
            return NSLocalizedString("Cursor Controls", comment: "Toggle for moving the caret from the keyboard")
        case .smartPackDefaulting:
            return NSLocalizedString("Smart Pack Defaulting", comment: "Toggle for auto-picking a pack to match the field")
        case .resultTape:
            return NSLocalizedString("Result Tape", comment: "Toggle for keeping recent calculator results")
        }
    }

    /// The rows Typing & Behavior presents (NP-UX-B3).
    ///
    /// Haptics, Key Click Sound and Cursor Controls are deliberately absent: Size & Feel already
    /// owns them and writes the *same* defaults keys (`hapticsEnabled`, `soundEnabled`,
    /// `cursorControlsEnabled`), so listing them here was two switches for one setting. The cases
    /// stay in this enum — they are still real settings, just no longer shown twice.
    static let typingBehaviorRows: [BehaviorSetting] = [
        .repurposeNextKey, .inlineCalculator, .liveMathPreview, .smartPackDefaulting, .resultTape
    ]

    /// One honest line describing what the toggle actually does. Copy drafted by Nectar against the
    /// keyboard source and locked by Maestro on 2026-08-09; `nil` for the cases this screen no
    /// longer presents.
    var subtitle: String? {
        switch self {
        case .repurposeNextKey:
            return NSLocalizedString("Makes the pack-switch key cycle your packs (tap) or open the pack picker (long-press) instead of just switching keyboards.", comment: "Typing behavior setting description")
        case .inlineCalculator:
            return NSLocalizedString("Type = to evaluate the expression right before your cursor.", comment: "Typing behavior setting description")
        case .liveMathPreview:
            return NSLocalizedString("Show a live result chip above the keyboard as you type an expression, before you press =.", comment: "Typing behavior setting description")
        case .smartPackDefaulting:
            return NSLocalizedString("Suggest a pack based on the field you're editing, instead of always opening on your default pack. Never overrides a pack you've picked yourself.", comment: "Typing behavior setting description")
        case .resultTape:
            return NSLocalizedString("Keep your recent calculator results; long-press return to bring one back.", comment: "Typing behavior setting description")
        case .haptics, .keyClickSound, .cursorControls:
            return nil
        }
    }

    /// SF Symbol used by the Studio row. Distinct from `imageName`, which is the legacy asset name
    /// still used by non-Studio surfaces.
    var symbolName: String {
        switch self {
        case .haptics: return "waveform"
        case .keyClickSound: return "speaker.wave.2"
        case .repurposeNextKey: return "arrow.triangle.2.circlepath"
        case .inlineCalculator: return "equal.square"
        case .liveMathPreview: return "function"
        case .cursorControls: return "arrow.left.and.right"
        case .smartPackDefaulting: return "wand.and.stars"
        case .resultTape: return "list.bullet.rectangle"
        }
    }

    var imageName: String {
        switch self {
        case .haptics: return "tap"
        case .keyClickSound: return "switch"
        case .repurposeNextKey: return "keyboard"
        case .inlineCalculator: return "math2"
        case .liveMathPreview: return "math"
        case .cursorControls: return "next"
        case .smartPackDefaulting: return "keyboard"
        case .resultTape: return "switch"
        }
    }

    var isOn: Bool {
        switch self {
        case .haptics: return UserPrefs.hapticsEnabled
        case .keyClickSound: return UserPrefs.soundEnabled
        case .repurposeNextKey: return UserPrefs.repurposeNextKey
        case .inlineCalculator: return UserPrefs.inlineCalculator
        case .liveMathPreview: return UserPrefs.liveMathPreview
        case .cursorControls: return UserPrefs.cursorControls
        case .smartPackDefaulting: return UserPrefs.smartPackDefaulting
        case .resultTape: return UserPrefs.lastResultTape
        }
    }

    func set(_ value: Bool) {
        switch self {
        case .haptics: UserPrefs.hapticsEnabled = value
        case .keyClickSound: UserPrefs.soundEnabled = value
        case .repurposeNextKey: UserPrefs.repurposeNextKey = value
        case .inlineCalculator: UserPrefs.inlineCalculator = value
        case .liveMathPreview: UserPrefs.liveMathPreview = value
        case .cursorControls: UserPrefs.cursorControls = value
        case .smartPackDefaulting: UserPrefs.smartPackDefaulting = value
        case .resultTape: UserPrefs.lastResultTape = value
        }
        SettingsSync.post()
        Analytics.logEvent(
            name: "behavior_setting_changed",
            attributes: ["setting": rawValue, Analytics.ParameterValue: value]
        )
    }
}
