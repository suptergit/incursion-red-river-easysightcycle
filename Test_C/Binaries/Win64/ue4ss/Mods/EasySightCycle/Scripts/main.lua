-- EasySightCycle 0.1.6 | suptergit | Implementation by Codex
local dir=assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local obj,cdo=dofile(dir.."helpers.lua")
local cfg=dofile(dir.."gameplay_settings.lua")
local cycle=dofile(dir.."cycle.lua")
local UE=require("UEHelpers")
local bind,read,release=dofile(dir.."input.lua")(obj,cdo)
local pc,ads,game,weapon,session,pending
local retry,blocked=0,false
local function reset()
    release()
    session,pending=nil,nil
end
local function same(a,b)
    return obj(a) and obj(b) and a:GetAddress()==b:GetAddress()
end

-- Read the live local array. Never assign weapon indices or ADS flags.
local function snapshot(w,point)
    local refs=w.LocSightComponents
    local current=w:GetCurrentSightComponent()
    local levels,ids={},{}
    local i,j,component,hybrid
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
        if same(current,sight) then
            i,j,component,hybrid=n,index,sight,paired
            assert(values[j],"invalid magnification index")
        end
    end
    if w:IsPointSightActive() then i,j=0,0 end
    assert(i and (i~=0 or point),"untracked sight")
    return assert(cycle.build(levels,point),"unsupported levels"),i,j,component,table.concat(ids," "),hybrid
end

local function toggleHybrid()
    local ability=assert(obj(StaticFindObject(
        "/Game/Blueprints/SimpleGameplayAbilitySystem/Abilities/SGA_ToggleMagnifier.SGA_ToggleMagnifier_C")))
    local abilities=assert(obj(pc:K2_GetPawn():GetAbilityComponent()))
    assert(abilities:TryStartAbilityByClass(ability),"magnifier unavailable")
end

-- Wait for each native operation to be observed before issuing another.
local function advance(w,now)
    local p=pending
    local list,i,j,s,id,hybrid=snapshot(w,session.point)
    assert(id==session.id,"attachment changed")
    if p.wait then
        assert(now<p.deadline,"native transition timed out")
        if now<p.ready or i~=p.wait or (p.level and j~=p.level) then return end
        p.wait,p.level=nil,nil
    end
    if i==p[1] and j==p[2] then
        pending=nil
        return
    end
    p.left=p.left-1
    assert(p.left>=0,"unexpected native order")
    p.deadline,p.ready=now+1.5,now+0.18
    -- Keep point as the destination while waiting for the HHS-1 to fold.
    -- On exit the normal level step restores 1x after leaving point.
    if p[1]==0 and i~=0 and hybrid and j==1 then
        p.wait,p.level=i,2
        toggleHybrid()
    elseif i==0 or p[1]==0 then
        p.wait=i==0 and p.last or 0
        ads:TriggerPointSight()
    elseif i~=p[1] then
        p.wait=i%p.last+1
        ads:ChangeSight()
    else
        p.wait,p.level=i,p[2]
        if hybrid then
            toggleHybrid()
        else
            s:SetMagnificationLevel(p[2]-1)
        end
    end
end

local function update()
    if not cfg.on(1) then blocked=false return reset() end
    if retry>0 then retry=retry-1 return end
    if not obj(pc) then pc=obj(UE.GetPlayerController()) end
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
        weapon,ads,blocked=w,nil,false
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
    if session and session.point~=point then return reset() end
    if not session then
        local _,_,_,_,id=snapshot(w,point)
        bind(pc)
        session={point=point,id=id}
        return
    end
    local delta=read(pc)
    if pending then return advance(w,now) end
    if not delta then return end
    local list,i,j,s,id=snapshot(w,point)
    if id~=session.id then return reset() end
    local target=cycle.step(list,i,j,delta,true,cfg.on(3))
    if not target then return end
    pending={target[1],target[2],last=#w.LocSightComponents,left=#w.LocSightComponents+2}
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
