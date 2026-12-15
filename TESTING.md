# Validation

Run ./test.sh from a clean checkout. The pure tests check every edge in both directions, inverted controls, endpoints, fixed optics, missing data and disabled behavior. Runtime doubles exercise input, pending transitions, manual state changes, point mode, weapon removal and timeout recovery. They cannot validate reflection, UMG or animation timing.

## First live test

- [ ] Record game and UE4SS versions. With other input mods off, enable debug in Gameplay. Reopen settings and restart to verify persistence and disabled controls.
- [ ] In a solo session, enter ADS with a variable optic. Check UE4SS.log for EasySightCycle, the weapon, ordered levels and IA_SwitchMagnificationLevel keys. Compare one step with native zoom. Stop if one input causes two steps.
- [ ] Traverse the example in README both ways. Reverse after every boundary and within an optic. Check both stops, rapid scrolling, held keys, alternate bindings, inverted direction and excluded point mode.
- [ ] Try manual cycle and point actions with Keep on and off. Check ADS exit, menus, alternate cameras, weapon swaps, missing optics, irons, fixed sights, magnifiers, attachment changes and mission reload.
- [ ] Disable mid-session and compare native controls. Test GrenadeWheel and Likho separately before combining. Record actual screen state, log excerpts and any missed or duplicate events.
- [ ] With the logged 4/8/16 and 1 configuration, leave the first optic at 8, release aim, scroll out once, then aim again. Confirm 8 is retained. Repeat with scroll in. Confirm no optic or point change outside ADS. In ADS check 16 → 8 → 4 → second optic → point and back. Check the log for confirmed steps and absence of axis errors.

## Gameplay menu regression checks (0.1.3)

- Change all five switches. Close and reopen Gameplay, then restart. Compare each highlight with settings.ini. Exactly one choice should be selected per row.
- Disable and re-enable EasySightCycle. Check that the four dependent choices survive and that the rows are disabled only while the mod is off.
- Hover each label and its buttons. Move directly to a native setting and back. Check the title, description and dismissal. Repeat with GrenadeWheel enabled.
