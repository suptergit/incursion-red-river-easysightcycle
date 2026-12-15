# Changelog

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
