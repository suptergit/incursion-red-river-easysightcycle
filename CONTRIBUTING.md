# Contributing to EasySightCycle

Start with the [contributors](README.md#contributors) and [technical notes](AGENTS.md). Keep changes focused and use English for code comments and documentation.

## Development

Lua sources live in `Test_C/Binaries/Win64/ue4ss/Mods/EasySightCycle/Scripts/`.

- Keep the reversible sequence in `cycle.lua` independent of UE4SS.
- Use `input.lua` for mapped controls and `main.lua` for live state and transitions.
- Keep menu labels and persisted defaults in sync across `gameplay_settings.lua` and `defaults.ini`.

## Testing and releases

1. Reproduce the problem and add a regression test. Run `./test.sh`.
2. Follow [the in-game checklist](TESTING.md). State which checks actually ran. Remove personal data from logs and screenshots.
3. Update the changelog and version references. Run `./package.sh` from a clean checkout and inspect the ZIP contents.
4. Tag the tested commit and publish the mod-only and UE4SS ZIPs from `dist/` on GitHub and Nexus Mods. Exclude user preferences, local paths, private keys, logs and game files.
