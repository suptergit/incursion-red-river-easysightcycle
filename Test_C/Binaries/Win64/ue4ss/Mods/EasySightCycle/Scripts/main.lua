-- EasySightCycle 0.2.1 | suptergit | Implementation by Codex
local dir=assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local obj,cdo=dofile(dir.."helpers.lua")
local cfg=dofile(dir.."gameplay_settings.lua")
local cycle=dofile(dir.."cycle.lua")
local UE=require("UEHelpers")
local bind,read,release=dofile(dir.."input.lua")(obj,cdo)
local pc,ads,game,weapon,session,pending
local retry,blocked=0,false
local folded -- index of the HHS-1 the mod folded for point mode
local function reset()
    release()
    session,pending=nil,nil
end
local function same(a,b)
    return obj(a) and obj(b) and a:GetAddress()==b:GetAddress()
end

-- UEHelpers returns the first player controller, which on a co-op host can
-- belong to a teammate.
local function localController()
    local first=obj(UE.GetPlayerController())
    if first and first:IsLocalPlayerController() then return first end
    for _,candidate in ipairs(FindAllOf("PlayerController") or {}) do
        local c=obj(candidate)
        if c and c:IsLocalPlayerController() then return c end
    end
end

-- Read the live local array. Never assign weapon indices or ADS flags.
-- With dark set the game blocks scopes, for example under night vision.
local function snapshot(w,point,dark)
    local refs=w.LocSightComponents
    local current=w:GetCurrentSightComponent()
    -- at: current level of each sight, pair: HHS-1, scope: skipped when dark.
    local s={dark=dark,sights={},at={},pair={},scope={}}
    local levels,ids={},{}
    for n=1,#refs do
        local sight=assert(obj(refs[n]),"missing sight")
        local data=sight:GetSightData()
        local array=data.MagnificationLevels
        local values={}
        for k=1,#array do
            local value=array[k]
            values[k]=type(value)=="number" and value or value:get()
        end
        local fixed=#values==0
        if fixed then values[1]=assert(tonumber(sight:GetMagnificationLevel())) end
        -- HHS-1 exposes two modes through the inventory action. Keep the
        -- session stable while the animation changes the active mode.
        local paired=#values==1 and sight:GetFullName():find("EOTECH_HHS-1_Hybrid_Sight",1,true)
        local mode=sight.SightModeKey:ToString()
        local index=fixed and 1 or sight.MagnificationIndex+1
        if paired then
            index=(values[1]>1 or (fixed and data.bIsScope)) and 2 or 1
            mode,values="HHS-1",{1,4}
        end
        ids[n]=sight:GetAddress().."/"..mode.."["..table.concat(values,",").."]"
        levels[n]=values
        s.sights[n],s.at[n],s.pair[n],s.scope[n]=sight,index,paired,data.bIsScope
        if same(current,sight) then
            s.i,s.j=n,index
            assert(values[index],"invalid magnification index")
        end
    end
    if w:IsPointSightActive() then s.i,s.j=0,0 end
    assert(s.i and (s.i~=0 or point),"untracked sight")
    s.list=assert(cycle.build(levels,point),"unsupported levels")
    if dark then
        -- Only the 1x mode of an HHS-1 stays usable.
        for k=#s.list,1,-1 do
            local n,j=s.list[k][1],s.list[k][2]
            if n~=0 and (s.pair[n] and j==2 or not s.pair[n] and s.scope[n]) then
                table.remove(s.list,k)
            end
        end
    end
    s.id=table.concat(ids," ")
    return s
end

-- Point mode returns to the optic that was active before it. While scopes are
-- blocked, the game picks the first usable optic instead.
local function behindPoint(w,s)
    local n,first=w.LocSightIndex+1,nil
    for _,v in ipairs(s.list) do
        if v[1]==n then return n end
        if v[1]~=0 then first=first or v[1] end
    end
    return assert(first,"no optic behind point mode")
end

local function toggleHybrid()
    local ability=assert(obj(StaticFindObject(
        "/Game/Blueprints/SimpleGameplayAbilitySystem/Abilities/SGA_ToggleMagnifier.SGA_ToggleMagnifier_C")))
    local abilities=assert(obj(pc:K2_GetPawn():GetAbilityComponent()))
    return abilities:TryStartAbilityByClass(ability)
end

-- Wait for each native operation to be observed before issuing another.
local function advance(w,now)
    local p=pending
    local s=snapshot(w,session.point,session.dark)
    local i,n=s.i,p[1]
    assert(s.id==session.id,"attachment changed")
    if p.wait then
        assert(now<p.deadline,"native transition timed out")
        if now<p.ready or not p.wait(s) then return end
        p.wait=nil
        if p.settle then pending=nil return end
    end
    if i==n and s.j==p[2] then
        pending=nil
        return
    end
    p.left=p.left-1
    assert(p.left>=0,"unexpected native order")
    p.deadline,p.ready=now+1.5,now+0.18
    local function sightIs(k) return function(v) return v.i==k end end
    local function levelIs(k,j) return function(v) return v.at[k]==j end end
    if n==0 and s.pair[i] and s.j==1 then
        -- Fold the HHS-1 to clear the view, in one motion with the change.
        assert(toggleHybrid(),"magnifier unavailable")
        folded=i
        p.wait=function(v) return v.i==0 and v.at[i]==2 end
        ads:TriggerPointSight()
    elseif s.pair[n] and s.at[n]==2 and p[2]==1 and (i==0 or s.dark) then
        -- Restore 1x while still in point mode and leave as soon as the mode
        -- changes. A folded HHS-1 also counts as a blocked scope.
        p.wait,p.ready=levelIs(n,1),now
        assert(toggleHybrid(),"magnifier unavailable")
    elseif i==0 or n==0 then
        p.wait=sightIs(i==0 and behindPoint(w,s) or 0)
        ads:TriggerPointSight()
    elseif i~=n then
        -- The game counts from its stored index. Under night vision that can
        -- be a blocked scope, and the first change then only catches up with
        -- the optic already shown.
        local k=w.LocSightIndex+1
        local function change()
            local from=k
            repeat k=k%#s.sights+1 until k==from or not (s.dark and s.scope[k])
            ads:ChangeSight()
        end
        change()
        if k==i then change() end
        p.wait=sightIs(k)
    else
        p.wait=levelIs(n,p[2])
        if s.pair[n] then
            assert(toggleHybrid(),"magnifier unavailable")
        else
            s.sights[n]:SetMagnificationLevel(p[2]-1)
        end
    end
end

-- React once to point mode being entered or left with the game's own key.
-- Returns true when a magnifier step was started.
local function manualPoint(w,now)
    local flag=w.bIsPointSight
    if flag==session.flag then return end
    session.flag=flag
    if flag==(folded~=nil) then return end
    local s=snapshot(w,session.point,session.dark)
    session.id=s.id
    if flag then
        local n=w.LocSightIndex+1
        if s.pair[n] and s.at[n]==1 and toggleHybrid() then
            folded=n
            pending={0,0,settle=true,deadline=now+1.5,ready=now,
                wait=function(v) return v.at[n]==2 end}
            return true
        end
    else
        local n=folded
        folded=nil
        if s.pair[n] and s.at[n]==2 and (s.i==n or s.i==0) then
            pending={n,1,left=#s.sights+2}
            advance(w,now)
            return true
        end
    end
end

local function update()
    if not cfg.on(1) then blocked=false return reset() end
    if retry>0 then retry=retry-1 return end
    if not obj(pc) then pc=localController() end
    if not pc then retry=30 return reset() end
    game=obj(game) or cdo("/Script/Engine.GameplayStatics")
    local pawn=obj(pc:K2_GetPawn())
    if not pawn or pc.bShowMouseCursor or game:IsGamePaused(pc) or not same(pc:GetViewTarget(),pawn) then
        return reset()
    end
    local w=obj(pawn.WeaponInHands)
    if not w then weapon,ads=nil,nil return reset() end
    if not same(weapon,w) or not obj(ads) or not same(ads.WeaponComponent,w) then
        reset()
        weapon,ads,blocked,folded=w,nil,false,nil
        for _,candidate in ipairs(FindAllOf("FirstPersonWeaponADS") or {}) do
            if same(candidate.WeaponComponent,w) then ads=candidate break end
        end
        if not ads then retry=60 return end
    end
    local alpha=ads:GetAimAlpha()
    if alpha<0.99 then
        blocked=false
        return reset()
    end
    if blocked then return end
    local now=game:GetTimeSeconds(pc)
    local point=cfg.on(2) and obj(w.LocPointSightComponent)~=nil
    if not point and w:IsPointSightActive() then return reset() end
    local dark=w:AreOpticsBlocked()
    if session and (session.point~=point or session.dark~=dark) then return reset() end
    if not session then
        local id=snapshot(w,point,dark).id
        bind(pc)
        session={point=point,dark=dark,id=id}
        return
    end
    local delta=read(pc)
    if pending then return advance(w,now) end
    if manualPoint(w,now) or not delta then return end
    local s=snapshot(w,point,dark)
    session.id=s.id
    local target=cycle.step(s.list,s.i,s.j,delta,true,cfg.on(3))
    if not target then return end
    if s.i==0 or (target[1]~=0 and target[1]<s.i) then
        -- Zooming in to another optic keeps the level it was left at, unless
        -- the mod folded the HHS-1.
        local n=s.i==0 and behindPoint(w,s) or target[1]
        target={n,s.pair[n] and (dark or folded==n) and 1 or s.at[n]}
    end
    pending={target[1],target[2],left=#s.sights+2}
    advance(w,now)
end

cfg.install(obj,cdo)
LoopInGameThreadAfterFrames(1,function()
    local ok=pcall(update)
    if not ok then
        blocked=true
        pcall(reset)
    end
end)
