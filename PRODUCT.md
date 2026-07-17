# Product

## Register

product

## Users

People who type numbers constantly on iPhone/iPad: finance and small-business folks, engineers and programmers, students, cooks, and everyday users who are tired of hunting for digits on the stock keyboard. They arrive having **already paid** for the app, so the job is delivering on the promise fast — not converting a free trial. Context of use: quick bursts inside other apps (Messages, Sheets, Notes, banking apps), often one-handed.

## Product Purpose

NumPad is a configurable numeric keyboard extension (with a growing full-QWERTY page) for iOS. It makes number entry dramatically faster and adds calculator-grade powers where you type: live math results, tax/tip, unit conversion, clipboard history, snippets, and swappable packs (Finance, Programmer, Units, Cooking, Date/Time…). Success = the keyboard gets **enabled** (the make-or-break step for any keyboard app), becomes the user's reflex for numbers, and à-la-carte packs / Pro lifetime sell on genuine utility.

## Brand Personality

Precise, quick, quietly delightful. A well-machined tool, not a toy — but one that rewards you with small moments of celebration when things click. Confidence without shouting.

## Anti-references

- Subscription-app onboarding ambushes (20-screen questionnaires ending in a hard paywall) — NumPad is a paid download; respect that.
- Sticker-book/gamified keyboard apps (Gboard-clone clutter, mascots).
- Anything that makes Settings enablement feel like a chore or an apology.

## Design Principles

1. **The demo is the pitch** — show the keyboard doing the thing, never a feature list.
2. **No one fails setup** — every path out of the enable step lands somewhere recoverable.
3. **Personalize early, invest early** — a user who picked their pack and theme finishes setup.
4. **Celebrate real milestones only** — confetti for enablement, not for tapping "next".
5. **Native fluency** — iOS conventions, SF type, standard controls; spectacle lives in motion and choreography, not invented affordances.

## Accessibility & Inclusion

- VoiceOver labels on all interactive elements (existing codebase pattern; keep it).
- `UIAccessibility.isReduceMotionEnabled` alternatives for every animation (existing pattern in onboarding transitions — extend to all new spectacle moments).
- Dynamic Type via `preferredFont` everywhere (existing pattern).
- Contrast: body text ≥ 4.5:1 in both light and dark themes.
