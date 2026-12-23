You are drafting App Store copy for NumPad (Calculator Keyboard), App Store app id 1072547160. DRAFT ONLY: do not touch App Store Connect, do not submit, publish, or post anything, do not edit git history.

Task: write an accurate en-US App Store description for the next version (2.1.2), keeping the current keyword coverage and selling strength.

Inputs:
- Live description and release notes: run `curl -s 'https://itunes.apple.com/lookup?id=1072547160&country=us'` and read `description`.
- Simulator capture notes from 2.1.1 (15): ~/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/CAPTURE_NOTES.md (and look at stills in raw/stills/ if useful).
- Corrected social captions: ~/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/captions.md
- Prior ASO work: ~/NumPad/marketing/aso-sales-audit/ (keyword research, custom product pages).
- You may read the app source in ~/NumPad (read only) to verify any feature claim.

Known inaccuracies in the live text:
1. "the answer floats above your cursor before you even reach for '='" - actually the live result shows as a chip on the keyboard bar, and in capture it needed an extra tap on the text field before it appeared.
2. "Units & Conversion ... live offline converter" and "Cooking & Baking ... cups-to-millilitres converter" - the converter is not its own key pack, its lower controls are clipped at default keyboard height, and no recipe conversion was demonstrated.
Key (the app developer) is separately fixing the converter height and possibly the chip trigger, so write TWO variants:
- Variant A "as shipped today": every claim true of 2.1.1 as captured.
- Variant B "after Key's fix": assumes the converter fits at default height and the chip appears without the extra tap; mark each sentence that depends on the fix with [needs fix verified].
Rules: no claim you cannot verify from the inputs or source; do not invent features, prices, ratings, or awards; do not mention subscriptions (live monetization is Lifetime Pro IAP only, existing Pro owners keep everything); keep under 4000 characters each; keep the existing section structure where it is true.

Output: write ~/NumPad/marketing/aso/description-v2.1.2-draft.md containing: a short change log (each live claim changed, why, and the evidence file), Variant A full text, Variant B full text, and a keyword-coverage check comparing live vs each variant. Then stop.
