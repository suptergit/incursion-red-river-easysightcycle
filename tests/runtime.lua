-- EasySightCycle 0.1.4 | suptergit | Implementation by Codex
-- Minimal reflected-object doubles. This exercises the real frame callback.
local function object(t)
    function t:IsValid() return true end
    function t:GetAddress() return tostring(self) end
    function t:GetFullName() return "mock" end
    return t
end
local function sight(levels)
    return object{SightModeKey={ToString=function() return "test" end},MagnificationIndex=0,
        GetSightData=function() return {MagnificationLevels=levels} end,
        SetMagnificationLevel=function(self,n) self.MagnificationIndex=n end}
end
local w=object{LocSightComponents={sight{1,4,8},sight{1,4},sight{1}},LocPointSightComponent=object{},idx=1}
function w:GetCurrentSightComponent() return self.LocSightComponents[self.idx] end
function w:IsPointSightActive() return self.point or false end
local ads=object{WeaponComponent=w,alpha=1}
function ads:GetAimAlpha() return self.alpha end
function ads:ChangeSight() if not self.stuck then w.idx=w.idx%3+1 end end
function ads:TriggerPointSight() w.point=not w.point end
local pawn=object{WeaponInHands=w}
local key,value,clock,tick,action,installed
local instances={}
function instances:Contains(a) return action==a end
function instances:Find() return {get=function() return {LastTriggeredWorldTime=value~=0 and clock or 0} end} end
local mapping={Key={KeyName={ToString=function() return "KeyboardTest" end}},Modifiers={},Triggers={},
    Action=object{Modifiers={},GetFName=function() return {ToString=function() return "IA_SwitchMagnificationLevel" end} end}}
local pc=object{PlayerInput={EnhancedActionMappings={mapping},ActionInstanceData=instances}}
function pc:K2_GetPawn() return pawn end
function pc:GetViewTarget() return pawn end
function pc:GetInputAnalogKeyState() return key=="KeyboardTest" and value or 0 end
function gameAnalog(_,k) return k.KeyName=="KeyboardTest" end
local sub=object{}
function sub:AddMappingContext() installed=true end
function sub:RemoveMappingContext() installed=false end
local game={Key_IsAnalog=gameAnalog,GetTimeSeconds=function() return clock end,IsGamePaused=function() return false end,
    GetLocalPlayerSubSystemFromPlayerController=function() return sub end}
function StaticFindObject() return {GetCDO=function() return game end} end
function StaticConstructObject()
    return object{MapKey=function(_,a,k) action,key=a,k.KeyName end}
end
function FName(k) return k end
function FindAllOf() return {ads} end
function LoopInGameThreadAfterFrames(_,fn) tick=fn end
function LoopInGameThreadWithDelay() end
package.loaded.UEHelpers={GetPlayerController=function() return pc end}
clock=0
local function frame(v)
    value=v or 0
    clock=clock+0.25
    tick()
end
dofile(arg[1].."/main.lua")
frame()
assert(installed and key=="KeyboardTest")
frame(-1)
assert(w.idx==2)
frame(1) -- busy, suppress
frame()
assert(w.idx==2 and w:GetCurrentSightComponent().MagnificationIndex==1)
frame(1)
frame()
frame()
assert(w.idx==1 and w:GetCurrentSightComponent().MagnificationIndex==0)
w.idx=3 -- manual
frame(-1)
frame()
assert(w.point)
frame(1)
frame()
assert(not w.point and w.idx==3)
ads.alpha=0.5
frame(-1)
assert(not installed)
ads.alpha=0
w.idx=1
frame(-1)
frame(1)
assert(not installed and w.idx==1 and w:GetCurrentSightComponent().MagnificationIndex==0)
ads.alpha=0.8
frame(-1)
assert(not installed)
ads.alpha=1
frame()
assert(installed)
pc.bShowMouseCursor=true
frame()
assert(not installed)
pc.bShowMouseCursor=false
mapping.Key.KeyName.ToString=function() return "MouseScrollDown" end
mapping.Modifiers={object{bX=true,GetClass=function() return {GetFName=function() return {ToString=function() return "InputModifierNegate" end} end} end}}
w.idx=1
frame()
frame(1)
frame()
assert(installed and w.idx==2)
ads.alpha=0
frame()
assert(not installed and w:GetCurrentSightComponent().MagnificationIndex==1)
mapping.Key.KeyName.ToString=function() return "KeyboardTest" end
mapping.Modifiers={}
w.idx=3
ads.alpha=1
frame()
assert(installed)
pawn.WeaponInHands=nil
frame()
assert(not installed)
pawn.WeaponInHands=w
frame()
ads.stuck=true
frame(1)
for _=1,8 do frame() end
assert(not installed)
-- A manual action wins even if its key is also mapped to zoom.
local function manual(name)
    return {Key=mapping.Key,Action=object{GetFName=function() return {ToString=function() return name end} end}}
end
for _,name in ipairs({"IA_CycleSights","IA_PointSight"}) do
    ads.alpha=0
    frame()
    pc.PlayerInput.EnhancedActionMappings={mapping,manual(name)}
    ads.alpha=1
    frame()
    assert(not installed,"shared key captured")
    ads.alpha=0
    frame()
    pc.PlayerInput.EnhancedActionMappings={mapping}
    ads.alpha=1
    frame()
    assert(installed)
end
print("Mock runtime tests passed")
