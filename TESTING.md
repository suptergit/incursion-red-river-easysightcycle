# Validation

Run ./test.sh from a clean checkout. The pure tests check every edge in both directions, inverted controls, endpoints, fixed optics, missing data and disabled behavior. Runtime doubles exercise input, pending transitions, manual state changes, point mode, weapon removal and timeout recovery. They cannot validate reflection, UMG or animation timing.

## First live test

- [ ] Record game and UE4SS versions. Start with other input mods off. Reopen settings and restart to verify persistence and disabled controls.
- [ ] In a solo session, enter ADS with a variable optic. Compare one step with native zoom. Stop if one input causes two steps.
- [ ] Traverse the example in README both ways. Reverse after every boundary and within an optic. Check both stops, rapid scrolling, held keys, alternate bindings, inverted direction and excluded point mode.
- [ ] Try manual cycle and point actions with both default and remapped keys. Check ADS exit, menus, alternate cameras, weapon swaps, missing optics, irons, fixed sights, magnifiers, attachment changes and mission reload.
- [ ] Disable mid-session and compare native controls. Test GrenadeWheel and Likho separately before combining. Record actual screen state and any missed or duplicate events.
- [ ] With the logged 4/8/16 and 1 configuration, leave the first optic at 8, release aim, scroll out once, then aim again. Confirm 8 is retained. Repeat with scroll in. Confirm no optic or point change outside ADS. In ADS check 16 → 8 → 4 → second optic → point and back.

## Gameplay menu regression checks (0.1.4)

- Change all three switches. Close and reopen Gameplay, then restart. Compare each highlight with settings.ini. Exactly one choice should be selected per row.
- Disable and re-enable EasySightCycle. Check that the two dependent choices survive and that the rows are disabled only while the mod is off.
- Hover each label and its buttons. Move directly to a native setting and back. Check the title, description and dismissal. Repeat with GrenadeWheel enabled.

## 0.2.0

The project owner verified these in game with the preceding test build. The release only removes its log line.

- [x] With a scope and a red dot, enter Point Shooting with its normal key and scroll in. The previous optic and magnification return.
- [x] Leave a scope at 4× with the normal Cycle Sights key and scroll back in from the red dot. It stays at 4×.
- [x] With night vision goggles down, cycle red dot ↔ Point Shooting and HHS-1 1× ↔ folded with Point Shooting. Raise the goggles and re-aim.
- [x] HHS-1 at 1×: enter Point Shooting with its normal key. The magnifier folds and 1× returns. From 4× it stays 4×.
- [x] Change a Gameplay switch, restart and confirm it persisted.
- [ ] Toggle another magnifier by hand while aiming. The next scroll counts.
- [ ] Cycle as a co-op host.

## 0.2.1

The project owner verified these in game.

- [x] With a blocked scope and two usable optics, such as a red dot and a canted sight, lower the goggles, aim and scroll out. The first scroll changes the optic.
- [x] Cycle to Point Shooting and back under night vision goggles.
- [x] Raise the goggles and cycle through all optics as before.

## HHS-1

- [ ] While fully aimed, cycle from 4× to 1× to Point Shooting and back. Check animation, camera and both endpoints.
- [ ] Change modes in the Weapon Wheel, then resume cycling. Repeat with Point Shooting disabled and direction reversed.
- [ ] Verify manual Toggle Magnifier and native controls outside ADS.
- [x] In 0.1.6, the project owner verified the HHS-1 folds before Point Shooting and returns to 1× when cycling back.
