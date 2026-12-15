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

## 0.1.1 live evidence from 0.1.0

UE4SS.log showed MouseScrollUp +1 and MouseScrollDown -1 followed by two input.lua:66 axis value unavailable failures. Digital events use the mapping sign even if GetInputAnalogKeyState returns zero. The SR-25 reported [4,8,16] and [1]. Since 0.1.2, release the mapping and cancel pending steps whenever GetAimAlpha falls below 0.99.

## 0.1.3 settings

The reported blank selections occurred with all five INI keys present. The mock reproduces an active index with cleared button highlights. Live root cause is unconfirmed. IRRBaseSettingSwitcherWidget exposes GetSwitcherRefByIndex and IRRBaseButtonWidget exposes bIsSelected and SetIsSelected(bool,bool). WB_GameplaySettings_C.OnSettingBarHovered takes a bool and a bar. WB_SingleSettingBar_C inherits IRRBaseSettingBarWidget, whose SettingDescriptor provides OverrideTitle and DescriptionRichText. Run tests/settings.lua via test.sh so it only writes temporary settings.
