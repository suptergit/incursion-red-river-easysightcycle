-- EasySightCycle 0.1.1 | suptergit | Implementation by Codex
local function asObject(value)
    local kind = type(value)
    if kind ~= "userdata" and kind ~= "table" then return nil end
    if type(value.IsValid) == "function" then
        if value:IsValid() then return value end
        return nil
    end
    -- Object arrays can return a UE4SS parameter wrapper instead of a UObject.
    if type(value.type) == "function" then
        local wrapper = value:type()
        if wrapper == "RemoteUnrealParam" or wrapper == "LocalUnrealParam" then
            local object = value:get()
            local objectType = type(object)
            if (objectType == "userdata" or objectType == "table")
                and type(object.IsValid) == "function" and object:IsValid() then
                return object
            end
        end
    end
    return nil
end
local function defaultObject(path)
    return StaticFindObject(path):GetCDO()
end
return asObject, defaultObject
