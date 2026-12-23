# NumPad — App Store review reply drafts (2026-11)

**Status:** DRAFT ONLY. Nothing has been posted to App Store Connect.
**App:** NumPad (id 1072547160)
**Pulled:** 2026-11-20, from the public iTunes customer-reviews RSS (JSON), read-only.
**Window:** reviews dated 2025-11-20 → 2026-11-20 (last 12 months).
**Criteria:** 1–3★, or any rating that reports a bug or asks a question.

## Feed coverage

| Feed | Entries returned | In 12-month window | Needs reply |
|---|---|---|---|
| US page 1 | 50 | 2 | 1 |
| US page 2 | 22 | 0 | 0 |
| US page 3 | 0 (empty) | 0 | 0 |
| GB page 1 | 7 | 1 | 1 |
| CA page 1 | 9 | 0 | 0 |
| AU page 1 | 6 | 0 | 0 |

The feeds go back to 2016, but only **3 reviews** fall inside the window. The one not listed below
is a US 5★ from 2026-07-07 ("Great 2.0 update to NumPad"). It raises no bug or question, so it gets
no reply here (an optional thank-you is up to Key).

## Reply drafts

| Storefront | Date | Stars | Title | Review excerpt | Reply draft | Issue tag |
|---|---|---|---|---|---|---|
| GB | 2025-12-21 | 1 | No longer working on IPhone | "The globe option has recently vanished so can't switch back to the standard keyboard … need to delete the keyboard to type letters." (v1.5.4) | Sorry for the trouble! Please update to the latest NumPad. On iPhones with Face ID, iOS puts its own 🌐 key just below the keyboard (bottom left). Tap it to switch keyboards, or press and hold to pick one from the list. If it's still missing, write to us from the app and we'll help. — The NumPad team | `keyboard-switching` / `bug` |
| US | 2026-05-16 | 3 | Tab | "App would be 5 star if there were a tab button" (v1.5.4) | Thanks for the suggestion! NumPad 2.0 adds a Tab key. In the Custom Keyboard builder you can drag it onto any slot from the Key Library. Custom Keyboard is part of Lifetime Pro, a one-time purchase that also unlocks every pack and the premium themes. — The NumPad team | `feature-request` / `tab-key` |

Character counts (both under 350): GB reply ≈ 300, US reply ≈ 295.

### Notes for Key before posting
- **GB (globe):** The 1.5.4 build is what dropped the key. Today the keyboard draws its own 🌐 key
  only when iOS asks for one (`needsInputModeSwitchKey`). On Face ID iPhones iOS provides the globe
  below the keyboard instead, which is probably what this user missed. The reply only points to
  that system key and doesn't promise a fix. "Write to us from the app" assumes a contact or
  feedback path exists in the shipped app. If there isn't one, change it to the support URL on the
  App Store listing.
- **US (Tab):** Tab is in the Custom Keyboard Key Library (`CustomKeys.tabToken`, `CustomKeyboardKeyLibrary`).
  The older free right-side-slot remap that could also hold Tab is now **hidden** (Custom Keys
  screen unsurfaced), so I didn't mention it. Before posting, confirm the shipped 2.0.x build includes
  Custom Keyboard with the drag-and-drop Key Library. If the drag-reorder kill switch
  (`custom_keyboard_drag_reorder_enabled`) is off in production, the Key Library is hidden too.
  In that case, change "drag it onto any slot from the Key Library" to "add it to any slot."
- None of the replies mention the conversion overlay (it's still clipped at default height),
  subscriptions, or any dates.

## Top issues summary (for Key)

1. **Very low review volume.** Only 3 reviews in 12 months across US/GB/CA/AU, and only 2 need a
   reply. The 2.0 launch drew a single (5★) review. Prompting for ratings after 2.0 looks weak or
   isn't firing. Worth checking the SwiftRater thresholds.
2. **Keyboard switching / globe key (1★, GB).** "Can't get back to my normal keyboard" is the most
   damaging kind of complaint for a keyboard extension. It showed up on 1.5.4, and older reviews
   ("doesn't work" / "can't enable", 2017–2020) are the same family of problem. Consider a short
   in-app tip about the system 🌐 key on Face ID iPhones.
3. **Missing keys / layout control (3★, US).** The Tab request continues a long-running theme in
   older reviews: $, #, X, ?, operators, sizing and position. 2.0's Custom Keyboard and height
   presets answer most of these, but only Pro buyers get the Custom Keyboard. The free remap of the
   right-side slots is currently hidden.
4. **Just outside the window (no reply drafted):** US 2★ 2025-09-09, "Last update askewed bottom app
   row" (bottom row not flush with the other rows on 1.5.4). Worth confirming 2.0 fixed it.
