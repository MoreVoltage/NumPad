//
//  QwertyTouchTracker.swift
//  NumPad
//
//  Pure multitouch typing state machine for the QWERTY page — models the native
//  keyboard's per-finger touch semantics (n-key rollover, slide-to-retarget,
//  modifier/layer slides) over an injected routing oracle. Implemented by the
//  keyboard-typing overhaul (workstream A).
//

import Foundation
import CoreGraphics

/// What touch semantics a key gets in `QwertyTouchTracker` — roles drive commit timing.
///
/// - `character`: commits on touch-UP; sliding re-routes ("retargets") the pending commit
///   to the key under the finger, exactly like the native keyboard.
/// - `modifier` (shift) and `layer` (123 / #+= / ABC): down-activated keys with slide
///   semantics — a touch that begins on one and lifts on a character key commits that
///   character via `.commitViaModifierSlide`, so the host can type it and restore the
///   previous layer/shift state.
/// - `backspace` / `space` / `special`: down-driven keys — the tracker only reports
///   `.specialDown`/`.specialUp` and the hosting view keeps its existing repeat-timer /
///   cursor-mode / tap handling driven off those, with commit timing unchanged.
enum QwertyTouchKeyRole: Equatable {
    case character
    case modifier
    case layer
    case backspace
    case space
    case special
}

/// Per-touch typing state machine matching native iOS keyboard semantics.
///
/// **Pure by construction** (same contract as `QwertyShiftMachine`/`QwertyTouchRouting`):
/// no UIKit, no timers, no clocks — timestamps arrive as parameters, geometry arrives as
/// an injected routing oracle (`routeKey`, typically the keyboard view's zero-dead-zone
/// `hitTest` routing with its outer-edge slop), and key semantics arrive as an injected
/// role classifier. Every event returns an ORDERED `[Action]` array the caller applies
/// synchronously, so behavior is fully unit-testable without synthesizing `UITouch`es.
///
/// **Rollover is the whole point:** each touch id is tracked independently in a
/// dictionary, so a second finger going down never disturbs the first — concurrent
/// character touches each commit on their own up, in up order, exactly like the native
/// keyboard's n-key rollover (and unlike `UIButton` tracking, which loses fast
/// overlapping taps).
///
/// A touch that slides off the routable area (the oracle returns `nil` beyond the view's
/// hit slop) keeps its last key highlighted but is marked *outside*: lifting there cancels
/// (the `touchUpOutside`/native drag-off-top behavior), sliding back in resumes. A
/// character touch that slides onto a NON-character key (shift, backspace, …) is treated
/// the same way — the native keyboard never lets a letter slide commit a modifier.
struct QwertyTouchTracker<KeyID: Hashable> {

    /// The lifecycle phase of one `UITouch`, translated by the caller.
    enum TouchPhase: Equatable {
        case began
        case moved
        case ended
        case cancelled
    }

    /// One visual/semantic consequence of an event, in application order. All cases are
    /// Equatable so tests can assert whole event transcripts.
    enum Action: Equatable {
        /// Press-highlight `key` (touch-down or a modifier slide entering it).
        case highlight(KeyID)
        /// Show the magnified key preview for `key` (the caller applies its own
        /// eligibility rules — e.g. iPhone-only, narrow character keys only).
        case showPreview(KeyID)
        /// The finger slid to a different character key: move highlight + preview.
        case retarget(from: KeyID, to: KeyID)
        /// Type `key` — always followed by `.release(key)` in the same batch.
        case commit(KeyID)
        /// Clear highlight/preview after a commit.
        case release(KeyID)
        /// Clear highlight/preview WITHOUT committing (lift while outside, system
        /// cancellation, a modifier slide leaving the key).
        case cancel(KeyID)
        /// A special-role key went down (backspace repeat, space cursor-arm, …).
        case specialDown(KeyID)
        /// A special-role key was released; `inside` is whether the finger was still on
        /// the key, mirroring `touchUpInside` vs `touchUpOutside`.
        case specialUp(KeyID, inside: Bool)
        /// A special-role key's touch was cancelled by the system.
        case specialCancel(KeyID)
        /// A touch that began on a modifier/layer key lifted on `character`: type it and
        /// restore whatever the modifier key changed away from.
        case commitViaModifierSlide(character: KeyID, restoreFrom: KeyID)
    }

    /// Read-only view of one live touch — the dwell/no-retarget signal the hosting view
    /// uses to hand a long-pressed alternate-bearing key off to the alternate-callout flow.
    struct TouchInfo: Equatable {
        let beganKey: KeyID
        let currentKey: KeyID
        let beganAt: TimeInterval
        let hasRetargeted: Bool
        let isOutside: Bool
        let isModifierSlide: Bool
    }

    // MARK: - Private per-touch state

    private struct CharacterTouch {
        var key: KeyID
        let beganKey: KeyID
        let beganAt: TimeInterval
        var hasRetargeted = false
        var isOutside = false
    }

    private struct SpecialTouch {
        let key: KeyID
        let beganAt: TimeInterval
        var isInside = true
    }

    private struct ModifierTouch {
        let origin: KeyID
        let beganAt: TimeInterval
        var slidTo: KeyID?
    }

    private enum Tracking {
        case character(CharacterTouch)
        case special(SpecialTouch)
        case modifier(ModifierTouch)
    }

    private let routeKey: (CGPoint) -> KeyID?
    private let roleForKey: (KeyID) -> QwertyTouchKeyRole
    private var touches: [Int: Tracking] = [:]

    // MARK: - API

    /// - Parameters:
    ///   - routeKey: The routing oracle: resolves a sampled location to a key, or `nil`
    ///     when the point is beyond the routable area (outside the keyboard + slop).
    ///   - role: Role classifier for a routed key. Only ever queried for keys the oracle
    ///     just returned — never for stored (possibly stale) identities.
    init(routeKey: @escaping (CGPoint) -> KeyID?,
         role: @escaping (KeyID) -> QwertyTouchKeyRole) {
        self.routeKey = routeKey
        self.roleForKey = role
    }

    /// The ids of every touch currently tracked.
    var activeTouchIDs: Set<Int> { Set(touches.keys) }

    /// Live state for one touch, or `nil` when the id isn't tracked.
    func info(for id: Int) -> TouchInfo? {
        guard let tracking = touches[id] else { return nil }
        switch tracking {
        case .character(let touch):
            return TouchInfo(beganKey: touch.beganKey,
                             currentKey: touch.key,
                             beganAt: touch.beganAt,
                             hasRetargeted: touch.hasRetargeted,
                             isOutside: touch.isOutside,
                             isModifierSlide: false)
        case .special(let touch):
            return TouchInfo(beganKey: touch.key,
                             currentKey: touch.key,
                             beganAt: touch.beganAt,
                             hasRetargeted: false,
                             isOutside: !touch.isInside,
                             isModifierSlide: false)
        case .modifier(let touch):
            return TouchInfo(beganKey: touch.origin,
                             currentKey: touch.slidTo ?? touch.origin,
                             beganAt: touch.beganAt,
                             hasRetargeted: touch.slidTo != nil,
                             isOutside: false,
                             isModifierSlide: true)
        }
    }

    /// Drops every tracked touch without emitting anything — page switches, backgrounding.
    mutating func reset() {
        touches = [:]
    }

    /// Removes one touch from typing tracking WITHOUT commit or cancel actions and returns
    /// the key it was on — the alternates handoff: after the dwell threshold the hosting
    /// view takes the touch over for the alternate callout and this tracker forgets it.
    @discardableResult
    mutating func detach(_ id: Int) -> KeyID? {
        guard let tracking = touches.removeValue(forKey: id) else { return nil }
        switch tracking {
        case .character(let touch): return touch.key
        case .special(let touch): return touch.key
        case .modifier(let touch): return touch.slidTo ?? touch.origin
        }
    }

    /// Feeds one touch event through the machine and returns the ordered actions the
    /// caller must apply synchronously. Unknown ids are ignored for every phase but
    /// `.began`; a `.began` for an id that is somehow still live cancels the stale touch
    /// first (defensive — callers should never reuse a live id).
    mutating func event(id: Int,
                        phase: TouchPhase,
                        point: CGPoint,
                        timestamp: TimeInterval) -> [Action] {
        switch phase {
        case .began:
            var actions: [Action] = []
            if touches[id] != nil {
                actions += event(id: id, phase: .cancelled, point: point, timestamp: timestamp)
            }
            guard let key = routeKey(point) else { return actions }
            switch roleForKey(key) {
            case .character:
                touches[id] = .character(CharacterTouch(key: key,
                                                        beganKey: key,
                                                        beganAt: timestamp))
                actions += [.highlight(key), .showPreview(key)]
            case .modifier, .layer:
                touches[id] = .modifier(ModifierTouch(origin: key, beganAt: timestamp))
                actions.append(.specialDown(key))
            case .backspace, .space, .special:
                touches[id] = .special(SpecialTouch(key: key, beganAt: timestamp))
                actions.append(.specialDown(key))
            }
            return actions

        case .moved:
            return reroute(id: id, point: point)

        case .ended:
            // The lift location counts: run the same re-routing a move would (so a lift
            // that crossed onto a neighboring key commits THAT key), then settle.
            var actions = reroute(id: id, point: point)
            guard let tracking = touches.removeValue(forKey: id) else { return actions }
            switch tracking {
            case .character(let touch):
                if touch.isOutside {
                    actions.append(.cancel(touch.key))
                } else {
                    actions += [.commit(touch.key), .release(touch.key)]
                }
            case .special(let touch):
                actions.append(.specialUp(touch.key, inside: touch.isInside))
            case .modifier(let touch):
                if let slid = touch.slidTo {
                    actions += [.commitViaModifierSlide(character: slid,
                                                       restoreFrom: touch.origin),
                                .release(slid),
                                .release(touch.origin)]
                } else {
                    // Released without ever reaching a character key: a plain tap of the
                    // modifier itself (a normal shift tap / layer tap for the host).
                    actions.append(.specialUp(touch.origin,
                                              inside: routeKey(point) == touch.origin))
                }
            }
            return actions

        case .cancelled:
            guard let tracking = touches.removeValue(forKey: id) else { return [] }
            switch tracking {
            case .character(let touch):
                return [.cancel(touch.key)]
            case .special(let touch):
                return [.specialCancel(touch.key)]
            case .modifier(let touch):
                if let slid = touch.slidTo {
                    return [.cancel(slid), .specialCancel(touch.origin)]
                }
                return [.specialCancel(touch.origin)]
            }
        }
    }

    // MARK: - Private

    /// Shared re-routing for `.moved` and the final sample of `.ended`.
    private mutating func reroute(id: Int, point: CGPoint) -> [Action] {
        guard let tracking = touches[id] else { return [] }
        switch tracking {
        case .character(var touch):
            var actions: [Action] = []
            if let routed = routeKey(point), routed == touch.key {
                touch.isOutside = false
            } else if let routed = routeKey(point), roleForKey(routed) == .character {
                actions.append(.retarget(from: touch.key, to: routed))
                touch.key = routed
                touch.hasRetargeted = true
                touch.isOutside = false
            } else {
                // Off the routable area, or over a non-character key: keep the last key
                // highlighted but stop treating the touch as committable until it's back.
                touch.isOutside = true
            }
            touches[id] = .character(touch)
            return actions

        case .special(var touch):
            touch.isInside = routeKey(point) == touch.key
            touches[id] = .special(touch)
            return []

        case .modifier(var touch):
            var actions: [Action] = []
            if let routed = routeKey(point), routed != touch.origin,
               roleForKey(routed) == .character {
                if let slid = touch.slidTo {
                    if slid != routed {
                        actions.append(.retarget(from: slid, to: routed))
                        touch.slidTo = routed
                    }
                } else {
                    actions += [.highlight(routed), .showPreview(routed)]
                    touch.slidTo = routed
                }
            } else if let slid = touch.slidTo {
                // Back on the origin, over another special key, or off the keyboard:
                // the pending slide-commit dissolves (visually and semantically).
                actions.append(.cancel(slid))
                touch.slidTo = nil
            }
            touches[id] = .modifier(touch)
            return actions
        }
    }
}
