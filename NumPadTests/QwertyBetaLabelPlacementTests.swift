//
//  QwertyBetaLabelPlacementTests.swift
//  NumPadTests
//
//  NP-2111 locked copy (OUTBOX/NUMPAD_2_1_11_LOCKED_COPY.md).
//
//  Two jobs:
//   1. Pin the exact locked strings to their wire points, so a well-meaning reword cannot
//      quietly weaken them (§1).
//   2. Enforce §2's hard placement rule — "(Beta)" lives on the in-app settings/paywall
//      surfaces and nowhere else, most importantly never in App Store metadata. That rule is
//      what keeps 3.0's future "out of beta" line true, and it is the kind of constraint that
//      erodes silently, so it gets a test rather than a comment.
//

import XCTest

final class QwertyBetaLabelPlacementTests: XCTestCase {

    /// §1 settings row title — possession scope + beta stage, in-app only.
    private static let lockedSettingsRowTitle = "NumPad Type (Beta) — English (QWERTY)"

    /// §1 paywall benefit row — Axis 3 at 3B (letters only; no emoji claim before the device gate).
    private static let lockedPaywallBenefit = "A full English letters page, so you never have to leave."

    private var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // NumPadTests
            .deletingLastPathComponent()   // repo root
    }

    private func source(_ relativePath: String) throws -> String {
        try String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)
    }

    private static let localizedLiteralPattern = try! NSRegularExpression(
        pattern: #"NSLocalizedString\(\s*"((?:\\.|[^"])*)""#
    )

    /// The user-visible localized literals declared in a source file — comments excluded.
    private func localizedLiterals(in relativePath: String) throws -> [String] {
        let source = try source(relativePath)
        let range = NSRange(source.startIndex..., in: source)
        return Self.localizedLiteralPattern.matches(in: source, range: range).compactMap {
            guard let literalRange = Range($0.range(at: 1), in: source) else { return nil }
            return String(source[literalRange])
        }
    }

    // MARK: - §1 strings are wired on the surfaces users actually reach
    //
    // These two are the ones that matter. After the 2026-07-29 Studio migration,
    // `ViewController.installContentShell()` installs `StudioTabBarController` (iPhone) or
    // `IPadStudioWorkspaceViewController` (iPad) — never `HomeViewController` or
    // `IPadSettingsSplitViewController`. The letters entry point users see is the Keyboard
    // Studio quick-change row and the screen it pushes.

    func test_liveKeyboardStudioRowUsesLockedSettingsRowTitle() throws {
        let source = try source("NumPad/Controllers/Studio/KeyboardStudioViewController.swift")
        XCTAssertTrue(
            source.contains(Self.lockedSettingsRowTitle),
            "The live Keyboard Studio letters row must carry the NP-2111 locked title"
        )
    }

    /// The Studio header is single-line and ellipsizes. The full locked string truncated to
    /// `English (Q...`, dropping the scope word the honesty rules depend on, so the screen title
    /// stays the short product name and the row above it carries the scope + stage label.
    func test_liveLettersScreenTitleStaysShortToAvoidTruncation() throws {
        let literals = try localizedLiterals(in: "NumPad/Controllers/Studio/LettersStudioViewController.swift")
        XCTAssertTrue(
            literals.contains("NumPad Type"),
            "The live Letters screen title should be the short product name"
        )
        XCTAssertFalse(
            literals.contains(Self.lockedSettingsRowTitle),
            "The long locked string truncates in the Studio header — keep it on the row, not here"
        )
    }

    // MARK: - Orphaned shells, kept consistent
    //
    // `HomeViewController` and `QwertySetupViewController` are not reachable in the shipping
    // app (zero construction sites; `StudioTabBarController.swift` calls the former "orphaned").
    // These assertions exist so the copy stays consistent if those shells are ever revived —
    // they are NOT evidence that a user can see the label. That distinction is the whole reason
    // NP-2111d existed: the first wire passed a green suite while surfacing nothing.

    func test_orphanedHomeRowStaysConsistentWithLockedTitle() throws {
        let source = try source("NumPad/Controllers/HomeViewController.swift")
        XCTAssertTrue(
            source.contains(Self.lockedSettingsRowTitle),
            "Orphaned HomeViewController should stay consistent with the locked title"
        )
    }

    func test_orphanedQwertySetupStaysConsistentWithLockedTitle() throws {
        let source = try source("NumPad/Controllers/QwertySetupViewController.swift")
        XCTAssertTrue(
            source.contains(Self.lockedSettingsRowTitle),
            "Orphaned QwertySetupViewController should stay consistent with the locked title"
        )
    }

    func test_paywallAdvertisesTheLettersPageWithoutAnEmojiClaim() throws {
        let source = try source("NumPad/Controllers/StoreViewController+Hero.swift")
        XCTAssertTrue(
            source.contains(Self.lockedPaywallBenefit),
            "Paywall benefit list must carry the NP-2111 locked letters-page row"
        )
        // Axis 3 is locked at 3B until the owner-run physical emoji gate passes. The upgrade to
        // 3A (§4) flips the paywall row and the callout together — never one alone.
        //
        // This inspects the *shipped literals* rather than the raw file: a comment explaining the
        // 3B lock legitimately says "emoji", and failing on that would punish the explanation
        // instead of the claim.
        for literal in try localizedLiterals(in: "NumPad/Controllers/StoreViewController+Hero.swift") {
            XCTAssertFalse(
                literal.lowercased().contains("emoji"),
                "Paywall must make no emoji claim while Axis 3 is locked at 3B: "
                    + literal.debugDescription
            )
        }
    }

    // MARK: - §2 placement rule

    /// Every localized literal containing "(Beta)" anywhere in the shipped app or keyboard code,
    /// paired with the file that declares it.
    private func betaLabelSites() throws -> [(file: String, literal: String)] {
        let pattern = try NSRegularExpression(
            pattern: #"NSLocalizedString\(\s*"((?:\\.|[^"])*)""#
        )
        var found: [(String, String)] = []
        for directory in ["NumPad", "Keyboard"] {
            let root = repoRoot.appendingPathComponent(directory)
            guard
                let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
            else { continue }
            for case let url as URL in walker where url.pathExtension == "swift" {
                guard !url.path.contains("/Pods/") else { continue }
                let source = try String(contentsOf: url, encoding: .utf8)
                let range = NSRange(source.startIndex..., in: source)
                for match in pattern.matches(in: source, range: range) {
                    guard let literalRange = Range(match.range(at: 1), in: source) else { continue }
                    let literal = String(source[literalRange])
                    guard literal.contains("(Beta)") else { continue }
                    found.append((url.lastPathComponent, literal))
                }
            }
        }
        return found
    }

    func test_betaLabelAppearsOnlyOnApprovedInAppSurfaces() throws {
        // Feature Flags (Beta) is a pre-existing Store *section* title, explicitly out of NP-2111
        // scope (§3 closing note). The settings row title is what this ticket adds.
        let approved: Set<String> = [
            "Feature Flags (Beta)",
            Self.lockedSettingsRowTitle,
        ]
        let sites = try betaLabelSites()
        XCTAssertFalse(sites.isEmpty, "Expected to find the settings row beta label")
        for site in sites {
            XCTAssertTrue(
                approved.contains(site.literal),
                "Unapproved (Beta) label \(site.literal.debugDescription) in \(site.file) — "
                    + "§2 restricts it to the in-app settings row and paywall surfaces"
            )
        }
    }

    func test_betaLabelNeverAppearsInAppStoreMetadata() throws {
        let metadataRoot = repoRoot.appendingPathComponent("fastlane/metadata")
        guard FileManager.default.fileExists(atPath: metadataRoot.path) else {
            return XCTFail("Expected fastlane/metadata to exist for this gate")
        }
        guard
            let walker = FileManager.default.enumerator(at: metadataRoot, includingPropertiesForKeys: nil)
        else { return XCTFail("Could not walk fastlane/metadata") }

        var offenders: [String] = []
        for case let url as URL in walker where url.pathExtension == "txt" {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            if text.lowercased().contains("(beta)") {
                offenders.append(url.lastPathComponent)
            }
        }
        XCTAssertTrue(
            offenders.isEmpty,
            "§2: \"(Beta)\" must never reach App Store metadata — found in: "
                + offenders.sorted().joined(separator: ", ")
        )
    }
}
