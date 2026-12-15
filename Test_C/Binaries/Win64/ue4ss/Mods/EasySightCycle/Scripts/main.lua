-- EasySightCycle 0.1.1 | suptergit | Implementation by Codex
local dir=assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local obj,cdo=dofile(dir.."helpers.lua")
local cfg=dofile(dir.."gameplay_settings.lua")
local cycle=dofile(dir.."cycle.lua")
local UE=require("UEHelpers")
local function log(...)
    if not cfg.on(5) then return end
    local parts={}
    for i=1,select("#",...) do parts[i]=tostring(select(i,...)) end
    print("[EasySightCycle] "..table.concat(parts," ").."\n")
end
local bind,read,release=dofile(dir.."input.lua")(obj,cdo,log)
local pc,ads,game,weapon,session,pending,previous
local lastHip
local retry,blocked=0,false
local function reset()
    release()
    session,pending,previous=nil,nil,nil
end
local function same(a,b)
    return obj(a) and obj(b) and a:GetAddress()==b:GetAddress()
end

-- Read the live local array. Never assign weapon indices or ADS flags.
local function snapshot(w,point,hip)
    local refs=w.LocSightComponents
    local current=w:GetCurrentSightComponent()
    local levels,ids={},{}
    local i,j,component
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
        ids[n]=sight:GetAddress().."/"..sight.SightModeKey:ToString().."["..table.concat(values,",").."]"
        levels[n]=values
        if same(current,sight) then
            i,j,component=n,fixed and 1 or sight.MagnificationIndex+1,sight
            assert(values[j],"invalid magnification index")
        end
    end
    if w:IsPointSightActive() then i,j=0,0 end
    assert(i and (i~=0 or point),"untracked sight")
    return assert(cycle.build(levels,point,hip),"unsupported levels"),i,j,component,table.concat(ids," ")
end

-- Wait for each native operation to be observed before issuing another.
local function advance(w,now)
    local p=pending
    local list,i,j,s,id=snapshot(w,session.point,session.hip)
    assert(id==session.id,"attachment changed")
    if p.wait then
        assert(now<p.deadline,"native transition timed out")
        if now<p.ready or i~=p.wait or (p.level and j~=p.level) then return end
        p.wait,p.level=nil,nil
    end
    if i==p[1] and (session.hip or j==p[2]) then
        log("confirmed",i,j,"point",i==0)
        pending=nil
        return
    end
    p.left=p.left-1
    assert(p.left>=0,"unexpected native order")
    p.deadline,p.ready=now+1.5,now+0.18
    if i==0 or p[1]==0 then
        p.wait=i==0 and p.last or 0
        log("toggle point",p.wait==0)
        ads:TriggerPointSight()
    elseif i~=p[1] then
        p.wait=i%p.last+1
        ads:ChangeSight()
    else
        p.wait,p.level=i,p[2]
        s:SetMagnificationLevel(p[2]-1)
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
        log("weapon",w:GetFullName())
        for _,candidate in ipairs(FindAllOf("FirstPersonWeaponADS") or {}) do
            if same(candidate.WeaponComponent,w) then ads=candidate break end
        end
        if not ads then retry=60 log("ADS unavailable") return end
    end
    local alpha=ads:GetAimAlpha()
    if alpha>0.01 and alpha<0.99 then
        if session then read(pc) end
        if pending and game:GetTimeSeconds(pc)>=pending.deadline then error("ADS transition timeout") end
        return
    end
    local hip=alpha<=0.01
    if hip~=lastHip then
        lastHip,blocked=hip,false
        log("mode",hip and "optics only" or "ADS")
        reset()
    end
    if blocked then return end
    local now=game:GetTimeSeconds(pc)
    local point=not hip and cfg.on(2) and obj(w.LocPointSightComponent)~=nil
    if not point and w:IsPointSightActive() then return reset() end
    if session and (session.keep~=cfg.on(4) or session.point~=point) then return reset() end
    if not session then
        local list,i,j,s,id=snapshot(w,point,hip)
        local labels={}
        for _,v in ipairs(list) do labels[#labels+1]=v[1].."/"..v[2] end
        log("sights",id,"order",table.concat(labels," "), "active",i,j)
        bind(pc,cfg.on(4))
        session={hip=hip,keep=cfg.on(4),point=point,id=id}
        return
    end
    local delta=read(pc)
    if pending then return advance(w,now) end
    if not delta and not cfg.on(5) then return end
    local list,i,j,s,id=snapshot(w,point,hip)
    if id~=session.id then log("configuration changed") return reset() end
    local state=i.."/"..j
    if state~=previous then log("sync",previous,"->",state,"point",i==0) previous=state end
    if not delta then return end
    local target,why=cycle.step(list,i,hip and 0 or j,delta,true,cfg.on(3))
    log("IA_SwitchMagnificationLevel",delta,state,why)
    if not target then return end
    log("requested",target[1],target[2])
    pending={target[1],target[2],last=#w.LocSightComponents,left=#w.LocSightComponents+2}
    advance(w,now)
end

cfg.install(obj,cdo)
LoopInGameThreadAfterFrames(1,function()
    local ok,err=pcall(update)
    if not ok then
        log("native fallback",err)
        blocked=true
        pcall(reset)
    end
end)
