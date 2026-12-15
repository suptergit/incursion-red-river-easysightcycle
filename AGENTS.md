# EasySightCycle development

Keep the repository independent. Treat GrenadeWheel and the game installation as read-only references. Use English for project files. Run ./package.sh before release. Update headers, archive name, README, LICENSE and CHANGELOG together. No public licensing decision was found in the local GrenadeWheel 1.11 tree. Confirm rights before publishing. Do not bundle the game, dumps or user preferences.

## Local evidence

The Steam directory is PROJECT QUARANTINE. Use a local UE4SS test installation. Consult UE4SS_ObjectDump.txt and UHTHeaderDump/Test_C/Public there. Recheck against the running build before claiming support.

- The object dump lists IA_SwitchMagnificationLevel, IA_CycleSights, IA_PointSight, IA_Aim and IA_ToggleMagnifier in /Game/Blueprints/InputSystem/InputActions. Separate zoom actions were absent. AdvancedSightsAndScopes ZoomIn/ZoomOut alone do not prove IRR uses that path.
- IRRBaseCharacter.WeaponInHands leads to WeaponComponent. Inspect LocSightComponents, LocPointSightComponent, LocSightIndex, GetCurrentSightComponent and IsPointSightActive. QUA_Weapon has a separate InstalledSights API. Avoid mixing them.
- SightComponent exposes GetSightData, MagnificationIndex, GetMagnificationLevel, SetMagnificationLevel, TrySwitchMagnificationLevel, SightModeKey and TryCycleSightMode. SightData has MagnificationLevels. A mode key alone cannot identify magnifier behavior.
- FirstPersonWeaponADS inherits WeaponComponent from FirstPersonWeaponSubObject. GetAimAlpha, ChangeSight, TriggerPointSight and RetargetSight exist. Headers prove signatures only. Verify actual order, delays, point exit target and camera updates. The 180 ms settle delay and 1.5 s timeout are provisional.
- GrenadeWheel-Release supplies the native settings panel pattern and EnhancedActionMappings/ActionInstanceData handling. Keep input local, release temporary contexts on failure, and avoid global hooks. Review the priority collision described in README.
- Keep cycle.lua free of UE dependencies. Add a failing test before changing edge behavior. Never infer live compatibility from mocks. Capture a real ADS log before extending magnifier or continuous-zoom support.
