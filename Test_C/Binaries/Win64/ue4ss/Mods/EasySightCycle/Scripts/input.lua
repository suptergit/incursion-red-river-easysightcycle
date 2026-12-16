-- EasySightCycle 0.1.6 | suptergit | Implementation by Codex
-- Temporary Enhanced Input context, following GrenadeWheel's capture pattern.
return function(obj,cdo)
    local active
    local options={bIgnoreAllPressedKeysUntilRelease=true,bForceImmediately=true,bNotifyUserSettings=false}
    local function release()
        if active and obj(active.sub) and obj(active.context) then
            active.sub:RemoveMappingContext(active.context,options)
        end
        active=nil
    end

    local function sign(modifiers)
        local factor=1
        for i=1,#modifiers do
            local m=assert(obj(modifiers[i]))
            assert(m:GetClass():GetFName():ToString()=="InputModifierNegate","unsupported modifier")
            if m.bX then factor=-factor end
        end
        return factor
    end

    local function bind(pc)
        local maps=pc.PlayerInput.EnhancedActionMappings
        local keys,seen={},{}
        local reserved={}
        for i=1,#maps do
            local map=maps[i]
            local a=obj(map.Action)
            local name=a and a:GetFName():ToString()
            if name=="IA_CycleSights" or name=="IA_PointSight" or name=="IA_ToggleMagnifier" then
                reserved[map.Key.KeyName:ToString()]=true
            elseif name=="IA_SwitchMagnificationLevel" then
                local key=map.Key.KeyName:ToString()
                assert(key~="None" and not seen[key] and #map.Triggers==0,"ambiguous or triggered mapping")
                seen[key]=true
                keys[#keys+1]={key=key, factor=sign(map.Modifiers)*sign(a.Modifiers)}
            end
        end
        -- Never consume a shared key used by a manual action.
        for i=#keys,1,-1 do
            if reserved[keys[i].key] then table.remove(keys,i) end
        end
        assert(#keys>0,"no independent zoom mapping")
        local sub=assert(obj(cdo("/Script/Engine.SubsystemBlueprintLibrary"):GetLocalPlayerSubSystemFromPlayerController(
            pc,StaticFindObject("/Script/EnhancedInput.EnhancedInputLocalPlayerSubsystem"))))
        local context=StaticConstructObject(StaticFindObject("/Script/EnhancedInput.InputMappingContext"),sub)
        for _,k in ipairs(keys) do
            local a=StaticConstructObject(StaticFindObject("/Script/EnhancedInput.InputAction"),context)
            a.ValueType=1
            a.bConsumeInput=true
            a.bConsumesActionAndAxisMappings=true
            a.TriggerEventsThatConsumeLegacyKeys=1
            k.fkey={KeyName=FName(k.key)}
            -- Digital scroll impulses may already read zero on the game thread.
            k.pulse=k.key=="MouseScrollUp" or k.key=="MouseScrollDown"
            k.analog=not k.pulse and cdo("/Script/Engine.KismetInputLibrary"):Key_IsAnalog(k.fkey)
            context:MapKey(a,k.fkey)
            k.action=a
            k.time=0
        end
        active={sub=sub,context=context,keys=keys}
        sub:AddMappingContext(context,90000,options)
    end
    local function read(pc)
        local instances=pc.PlayerInput.ActionInstanceData
        local dir
        for _,k in ipairs(active.keys) do
            local t=instances:Contains(k.action) and instances:Find(k.action):get().LastTriggeredWorldTime or 0
            local raw=not k.pulse and pc:GetInputAnalogKeyState(k.fkey) or 0
            local v=(k.analog and raw or 1)*k.factor
            if t>0 and t~=k.time and not k.down then
                assert(v~=0,"axis value unavailable")
                local d=v>0 and -1 or 1
                assert(not dir or dir==d,"conflicting zoom keys")
                dir=d
            end
            k.time=t
            k.down=raw~=0
        end
        return dir
    end
    return bind,read,release
end
