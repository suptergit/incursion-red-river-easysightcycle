![EasySightCycle banner](docs/images/EasySightCycle-Header.png)

# EasySightCycle for Incursion Red River

**Contributors** · [suptergit](https://github.com/suptergit) · [Codex](#contributors)

**0.1.6 · UE4SS Lua · Experimental**

Cycle through optics, magnification levels and point shooting using the existing zoom controls.

EasySightCycle captures zoom input only while fully aiming down sights. Leaving ADS releases the temporary input mapping and cancels pending steps. Outside ADS, native controls remain active.

**Example going out in ADS**
8× → 4× → 1× | 4× → 1× | Red dot | Point shooting

While aiming down sights, going in retraces the same steps. Both ends stop. The mod reads the current component and level on each request. It uses native ADS and magnification calls. There is no custom camera or zoom calculation.

## In-game screenshots

The same range in three views, shown in zoom-out order. Select an image to open the full-resolution screenshot.

| Magnified scope | Red dot | Point shooting |
|:---:|:---:|:---:|
| [![Targets seen through the magnified scope](docs/images/scope.png)](docs/images/scope.png) | [![Wide view through the red dot](docs/images/red-dot.png)](docs/images/red-dot.png) | [![Unobstructed range view in point shooting mode](docs/images/point-shooting.png)](docs/images/point-shooting.png) |

## Test status

Target environment from GrenadeWheel 1.11 is IRR 1.4.0.5 with UE4SS 4.0.0 on Windows or Linux via Proton. The project owner verified the HHS-1 Point Shooting transition in game with 0.1.6. Automated Lua tests cover the transition in both directions.

## Install on Windows or Linux

1. Close the game. Choose one ZIP from [GitHub Releases](https://github.com/suptergit/incursion-red-river-easysightcycle/releases/latest) or [Nexus Mods](https://www.nexusmods.com/incursionredriver/mods/493?tab=files). For a first install, use **-with-UE4SS.zip**. If UE4SS 4.0.0 and UEHelpers are already installed, use the smaller **mod-only ZIP** to preserve your loader settings.
2. Extract the ZIP into the game directory containing Test_C. Check for `Test_C/Binaries/Win64/ue4ss/Mods/EasySightCycle/enabled.txt`. From source, copy the Test_C tree into the same location.
3. Start with other input mods disabled. Open Settings → Gameplay → EasySightCycle. Follow [the checklist](TESTING.md).
4. To uninstall, close the game and remove only the EasySightCycle directory. Back up settings.ini first if desired.

## Gameplay settings

| Native On/Off switch | Default | Effect |
|---|---|---|
| Enable EasySightCycle | On | Release the temporary mapping when off and disable subordinate controls |
| Include Point Shooting | On | Append point shooting when a local point component exists |
| Reverse Cycle Direction | Off | Swap the two directions |

Changes apply immediately and are saved in settings.ini beside enabled.txt. The original Cycle Sights and Point Shooting bindings always remain available. Shared keys are left to the game.

## Limitations and fallback

* The adapter assumes the local component array follows the native order, indices are zero-based, positive input zooms in and ChangeSight advances one position. Returning to a previous sight may visibly pass through intermediate sights. The requested sequence itself never wraps.
* The temporary context follows current Enhanced Input keys when entering ADS. Only simple keys and axes with optional Negate modifiers are intended. Complex triggers, shared bindings, menus without a cursor and remapping mid-ADS need live checks. A failed operation can lose the current input or leave an intermediate sight selected. Change aiming mode to retry.
* Empty or invalid sight lists fall back to native input. An empty level array with a positive measured magnification is treated as fixed. There is no verified continuous-zoom detector. Disable the mod for continuous optics. Iron sights, red dots and holographic sights require a readable component. The HHS-1 supports 4× ↔ 1× ↔ Point Shooting while fully aimed. The mod waits for 4× before entering Point Shooting and restores 1× on return. Disable Include Point Shooting to stop at 1×. Other magnifiers remain manual.
* Manual changes are read before the next request. Avoid manual switches during a pending transition. If point shooting is excluded and entered manually, input falls back to native behavior.
* GrenadeWheel also inserts settings and temporarily consumes wheel input at priority 100000. EasySightCycle uses 90000. [Likho’s Point and Shoot](https://www.nexusmods.com/incursionredriver/mods/268) may compete for point state. Neither combination is verified.

## Development

Run `./test.sh` with Lua and luac, then `./package.sh` with zip and unzip. The archive under dist excludes user choices. See [engineering notes](AGENTS.md), [tests](TESTING.md), [changes](CHANGELOG.md) and [rights](LICENSE).

## Contributors

- [suptergit](https://github.com/suptergit) · Project owner, feature design, in-game testing and screenshots
- Codex · Implementation, automated tests and documentation

See the [contribution guide](CONTRIBUTING.md) for development and release checks.

## Acknowledgements
- [GrenadeWheel](https://github.com/suptergit/incursion-red-river-grenadewheel) · Settings and input patterns
- [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) · Runtime
