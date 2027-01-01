-- EasySightCycle 0.2.1 | suptergit | Implementation by Codex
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
setmetatable(w,{__index=function(_,k) if k=="LocSightIndex" then return w.idx-1 end if k=="bIsPointSight" then return w.point or false end end})
function w:AreOpticsBlocked() return self.blocked or false end
function w:GetCurrentSightComponent() return self.LocSightComponents[self.idx] end
function w:IsPointSightActive() return self.point or false end
local ads=object{WeaponComponent=w,alpha=1}
function ads:GetAimAlpha() return self.alpha end
function ads:ChangeSight() if not self.stuck then w.idx=w.idx%#w.LocSightComponents+1 end end
function ads:TriggerPointSight() w.point=not w.point end
local pawn=object{WeaponInHands=w}
local key,value,clock,tick,action,installed
local instances={}
function instances:Contains(a) return action==a end
function instances:Find() return {get=function() return {LastTriggeredWorldTime=value~=0 and clock or 0} end} end
local mapping={Key={KeyName={ToString=function() return "KeyboardTest" end}},Modifiers={},Triggers={},
    Action=object{Modifiers={},GetFName=function() return {ToString=function() return "IA_SwitchMagnificationLevel" end} end}}
local pc=object{PlayerInput={EnhancedActionMappings={mapping},ActionInstanceData=instances}}
function pc:IsLocalPlayerController() return true end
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
local remote=object{IsLocalPlayerController=function() return false end}
function remote:K2_GetPawn() error("remote controller used") end
function FindAllOf(class) return class=="PlayerController" and {remote,pc} or {ads} end
function LoopInGameThreadAfterFrames(_,fn) tick=fn end
function LoopInGameThreadWithDelay() end
package.loaded.UEHelpers={GetPlayerController=function() return remote end}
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
for _,name in ipairs({"IA_CycleSights","IA_PointSight","IA_ToggleMagnifier"}) do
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
ads.alpha=0
frame()
local hybrid=sight{1}
local zoom,toggles=true,0
function hybrid:GetFullName() return "BP_EOTECH_HHS-1_Hybrid_Sight_C_0.Sight" end
function hybrid:GetSightData() return {MagnificationLevels={zoom and 4 or 1},bIsScope=zoom} end
function hybrid.SightModeKey:ToString() return tostring(zoom) end
function hybrid:SetMagnificationLevel() error("wrong zoom path") end
local ability=object{}
local find=StaticFindObject
function StaticFindObject(path)
    if path:match("SGA_ToggleMagnifier_C$") then return ability end
    return find(path)
end
function pawn:GetAbilityComponent()
    return object{TryStartAbilityByClass=function(_,cls)
        assert(cls==ability)
        toggles=toggles+1
        return true
    end}
end
w.LocSightComponents,w.idx,w.point={hybrid},1,false
ads.alpha=1
frame()
frame(-1)
frame()
assert(toggles==1 and not w.point,"expected pending HHS switch")
zoom=false
frame()
frame(-1)
frame()
assert(w.point and toggles==2,"fold and enter point together")
zoom=true
frame()
assert(w.point and toggles==2)
frame()
frame(1)
assert(w.point and toggles==3,"restore 1x before leaving point")
frame()
assert(w.point and toggles==3,"request 1x once")
zoom=false
frame()
assert(not w.point and toggles==3)
frame()
frame(1)
assert(toggles==4)
zoom=true
frame()
frame(1)
assert(toggles==4 and not w.point)
frame()
zoom=false -- manual wheel switch
frame(-1)
assert(w.point and toggles==5)
for _=1,8 do frame() end
assert(not installed and toggles==5,"a magnifier that never folds times out")
-- Leaving manual point mode restores whichever optic was active before it.
local function setup(sights,idx)
    ads.alpha,ads.stuck=0,false
    frame()
    w.LocSightComponents,w.idx,w.point,w.blocked=sights,idx,false,false
    ads.alpha=1
    frame()
    assert(installed)
end
for idx=1,2 do
    setup({sight{1,4},sight{1}},idx)
    w.point=true
    frame()
    frame(1)
    for _=1,8 do frame() end
    assert(installed and not w.point and w.idx==idx,"point exit from optic "..idx)
end
frame(-1)
frame()
assert(w.point,"cycle continues after point exit")
-- Leaving manual point mode keeps the magnification that was in use.
setup({sight{1,4,8},sight{1}},1)
w.LocSightComponents[1].MagnificationIndex=2
w.point=true
frame()
frame(1)
for _=1,8 do frame() end
assert(installed and not w.point and w.LocSightComponents[1].MagnificationIndex==2,"keep magnification")
zoom=true
setup({hybrid},1)
w.point=true
frame()
toggles=0
frame(1)
for _=1,8 do frame() end
assert(installed and not w.point and zoom and toggles==0,"keep 4x after manual point")

-- Blocked scopes, following the native functions: the game skips scopes and
-- shows point mode when no other optic is left.
local plain={w.IsPointSightActive,w.GetCurrentSightComponent,ads.ChangeSight}
local function scope(n) return w.blocked and w.LocSightComponents[n]:GetSightData().bIsScope end
local function effective()
    if not scope(w.idx) then return w.idx end
    for n in ipairs(w.LocSightComponents) do if not scope(n) then return n end end
end
function w:IsPointSightActive() return self.point or not effective() end
function w:GetCurrentSightComponent()
    if self:IsPointSightActive() then return self.LocPointSightComponent end
    return self.LocSightComponents[effective()]
end
function ads:ChangeSight()
    for k=1,#w.LocSightComponents-1 do
        local n=(w.idx-1+k)%#w.LocSightComponents+1
        if not scope(n) then w.idx=n return end
    end
end
function pawn:GetAbilityComponent()
    return object{TryStartAbilityByClass=function() zoom=not zoom toggles=toggles+1 return true end}
end
local function lens(levels)
    local s=sight(levels)
    s.GetSightData=function() return {MagnificationLevels=levels,bIsScope=true} end
    return s
end
local function scroll(v) frame(v) for _=1,8 do frame() end assert(installed,"cycling stopped") end
local function dark(sights,idx) setup(sights,idx) w.blocked=true frame() frame() assert(installed) end
-- The scope may still be the selected index while the game shows the red dot.
for idx=1,2 do
    dark({lens{1,4},sight{1}},idx)
    for _=1,2 do
        scroll(-1)
        assert(w.point,"red dot to point")
        scroll(1)
        assert(not w.point and effective()==2,"point to red dot")
        scroll(1)
        assert(not w.point and effective()==2,"blocked scope is not a target")
    end
end
-- With two usable optics, the first change must not stall on the hidden index.
for _,first in ipairs({"scope","HHS-1"}) do
    zoom=true
    dark({first=="scope" and lens{1,4} or hybrid,sight{1},sight{1}},1)
    assert(effective()==2)
    scroll(-1)
    assert(effective()==3 and not w.point,"first change from a blocked "..first)
    scroll(-1)
    assert(w.point)
    scroll(1)
    assert(effective()==3 and not w.point)
    scroll(1)
    assert(effective()==2 and not w.point)
end
dark({lens{1,4}},1)
scroll(1)
scroll(-1)
assert(not w.point,"scope only leaves nothing to cycle")
dark({sight{1},lens{1,4},sight{1}},1)
scroll(-1)
assert(w.idx==3 and not w.point,"skip a blocked scope")
scroll(1)
assert(w.idx==1)
-- HHS-1: 1x and folded with point mode, alone or beside another optic.
for _,sights in ipairs({{hybrid},{hybrid,sight{1}},{lens{1,4},hybrid}}) do
    zoom=false
    local at=sights[1]==hybrid and 1 or 2
    dark(sights,at)
    if sights[2] and at==1 then scroll(-1) assert(w.idx==2) scroll(1) assert(w.idx==1) end
    if #sights==1 or at==2 then
        for _=1,2 do
            scroll(-1)
            assert(zoom and w:IsPointSightActive(),"fold into point")
            scroll(1)
            assert(not zoom and not w.point and effective()==at,"restore 1x")
        end
    end
end
-- An HHS-1 left at 4x when the goggles come down. Raise them again after.
zoom=true
dark({hybrid},1)
assert(w:IsPointSightActive())
scroll(1)
assert(not zoom and not w:IsPointSightActive())
scroll(-1)
w.blocked=false
frame()
frame()
assert(installed and zoom and w.point,"stay in point when the goggles go up")
scroll(1)
assert(not zoom and not w.point)
-- The game's own key: fold from 1x, restore 1x, leave 4x alone.
for _,night in ipairs({false,true}) do
    local function start(z)
        zoom=z
        setup({hybrid},1)
        w.blocked=night
        frame()
        frame()
        frame()
        toggles=0
    end
    local function press() w.point=not w.point for _=1,8 do frame() end assert(installed) end
    start(false)
    for _=1,2 do
        press()
        assert(w.point and zoom,"fold after manual entry")
        press()
        assert(not w:IsPointSightActive() and not zoom,"restore after manual exit")
    end
    press()
    scroll(1)
    assert(not w:IsPointSightActive() and not zoom,"scroll out of manual point")
    scroll(-1)
    press()
    assert(not w:IsPointSightActive() and not zoom,"key after scrolling into point")
    -- Aim released in point mode, then point mode left before aiming again.
    press()
    ads.alpha=0
    frame()
    w.point=false
    ads.alpha=1
    for _=1,8 do frame() end
    assert(not zoom,"restore on the next aim")
end
zoom=true
setup({hybrid},1)
frame()
toggles=0
w.point=true
for _=1,4 do frame() end
w.point=false
for _=1,4 do frame() end
assert(zoom and toggles==0,"4x is left alone")
-- An optic left with the game's own key keeps its level when zooming in.
setup({sight{1,4},sight{1}},1)
w.LocSightComponents[1].MagnificationIndex=1
w.idx=2
frame()
scroll(1)
assert(w.idx==1 and w.LocSightComponents[1].MagnificationIndex==1,"keep level of the other optic")
-- Goggles changing during a step cancel it without stopping the mod.
setup({lens{1,4},sight{1}},2)
frame(1)
w.blocked=true
frame()
frame()
assert(installed)
w.blocked=false
w.IsPointSightActive,w.GetCurrentSightComponent,ads.ChangeSight=table.unpack(plain)
-- A manual mode change must not swallow the next scroll.
setup({sight{1,4},sight{1}},2)
w.LocSightComponents[2].SightModeKey={ToString=function() return "changed" end}
frame(-1)
assert(installed and w.point,"scroll after mode change")
print("Mock runtime tests passed")
