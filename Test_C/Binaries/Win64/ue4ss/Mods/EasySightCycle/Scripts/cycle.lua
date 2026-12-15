-- EasySightCycle 0.1.1 | suptergit | Implementation by Codex
-- Levels are ascending in the SDK array. Point uses sight 0.
local M = {}
function M.build(sights, point, hip)
    local list = {}
    for i,levels in ipairs(sights) do
        if #levels == 0 then return nil end
        for j=#levels,1,-1 do
            if not (levels[j]>0) or (j>1 and levels[j]<=levels[j-1]) then return nil end
            if not hip or j==1 then list[#list+1]={i,hip and 0 or j} end
        end
    end
    if #list==0 then return nil end
    if point and not hip then list[#list+1]={0,0} end
    return list
end

function M.step(list,i,j,delta,enabled,reverse)
    if not enabled or not list then return nil,"native" end
    if reverse then delta=-delta end
    for n,v in ipairs(list) do
        if v[1]==i and v[2]==j then
            return list[n+delta],list[n+delta] and "move" or "endpoint"
        end
    end
    return nil,"unknown"
end
return M
