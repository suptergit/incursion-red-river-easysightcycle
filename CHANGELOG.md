# Changelog

## 0.2.1 — 2027-01-01

- Fix the first optic change under night vision goggles with two or more usable optics, such as a red dot and a canted sight beside a scope. Previously cycling could stop until aim was released. Verified in game by the project owner.

## 0.2.0 — 2026-12-27

Verified in game by the project owner, except the co-op change.

- Cycle under night vision goggles. The game blocks scopes while they are down, so the sequence contains the usable optics and Point Shooting. The HHS-1 switches between 1× and folded with Point Shooting.
- Fold the HHS-1 and enter Point Shooting in one motion. It also folds when Point Shooting is entered from 1× with the game's own key, and returns to 1× afterwards.
- Leaving manually entered Point Shooting returns to the optic and magnification used before it. Previously cycling could stop until aim was released.
- Keep the magnification of an optic when zooming in to it from another optic.
- Keep the first scroll after a manual sight mode change.
- Save settings through a temporary file so a crash cannot reset them.
- Select the local player controller on a co-op host. Not tested in co-op.

## 0.1.6 — 2026-12-16

Add the HHS-1 to the cycle while fully aimed. The zoom-out sequence is 4× → 1× → Point Shooting. The magnifier folds to 4× before Point Shooting and returns to 1× when cycling back. The project owner verified the transition in game.

## 0.1.5 — 2026-12-16

Add the HHS-1 magnifier to the ADS cycle and preserve manual Toggle Magnifier mappings. Tested with simulated objects only.

## 0.1.4 — 2026-12-15

Remove debug logging and the Debug Logging and Keep Original Keybindings switches. Always preserve manual Cycle Sights and Point Shooting bindings, including keys shared with zoom. Older keep and debug values are ignored.

## 0.1.3 — 2026-12-15

Restore saved On/Off highlights when Gameplay settings reopen or switches rebuild. Ignore incomplete selections, retry failed saves and show a distinct native hover description for each setting.

## 0.1.2 — 2026-12-15

Limit cycling to full ADS. Release input and cancel pending steps when leaving ADS. Keep digital scroll handling from 0.1.1.

## 0.1.1 — 2026-12-15

Use mapped direction for digital scroll events even when the analog sample is zero. Switch optics only outside ADS and preserve native levels. Added runtime regression tests.

## 0.1.0 — 2026-12-15

Initial local prototype. Adds reversible discrete states, a temporary Enhanced Input context, native ADS requests with confirmation and timeout, persistent Gameplay switches, diagnostics, Lua tests and mod-only packaging. Live verification pending.
