-- EasySightCycle 0.2.1 | suptergit | Implementation by Codex
-- Run against an isolated copy of the settings module and defaults.
local dir=arg[1].."/Scripts/"
local tick
function LoopInGameThreadWithDelay(_,fn) tick=fn end
function FName(s) return s end
function FText(s) return {ToString=function() return s end} end
package.loaded.UEHelpers={}
local function button()
    return {GetAddress=function(self) return tostring(self) end,bIsSelected=false,SetIsSelected=function(self,v) self.bIsSelected=v end}
end
local function row()
    local sw={GetAddress=function(self) return tostring(self) end,SwitchersSetup={{ButtonClass="switch",ButtonType=1}},index=-1}
    function sw:SetupSwitchers() self.buttons={button(),button()} self.index=-1 end
    function sw:GetSwitcherCount() return #self.buttons end
    function sw:GetActiveSwitcherIndex() return self.index end
    function sw:GetSwitcherRefByIndex(i) return self.buttons[i+1] end
    function sw:SetSwitcherIndex(i)
        if i==self.index then return end -- native no-op with stale active index
        self.index=i
        for n,b in ipairs(self.buttons) do b.bIsSelected=n==i+1 end
    end
    local label={}
    function label:GetText() return self.text end
    function label:SetText(t) self.text=t end
    return {W_IRR_Setting_Switcher=sw,SettingDescriptor={},LabelText=label,
        TypeSwitcher={GetActiveWidgetIndex=function() return 1 end,SetActiveWidgetIndex=function() end},
        GetAddress=function(self) return tostring(self) end,
        GetParent=function(self) return self.parent end,GetClass=function() return "row" end,
        SetIsEnabled=function(self,v) self.enabled=v end,IsHovered=function(self) return self.hover end}
end
local function panel()
    local p={rows={},visible=true,ToggleStaminaAndHealth=row()}
    function p:GetFullName() return "Gameplay" end
    function p:GetAddress() return tostring(self) end
    function p:GetOwningPlayer() return self end
    function p:IsVisible() return self.visible end
    function p:OnSettingBarHovered(show,r) self.info=show and r.SettingDescriptor.DescriptionRichText:ToString() or nil end
    function p:GetChildIndex(r) return r.pos end
    function p:GetChildrenCount() return #self.rows+1 end
    function p:AddChild(r)
        table.insert(self.rows,r)
        r.parent,r.pos=self,#self.rows
        return {}
    end
    p.ToggleStaminaAndHealth.parent,p.ToggleStaminaAndHealth.pos=p,0
    return p
end
local a,b=panel(),panel()
function FindAllOf() return {a,b} end
local function loadSettings()
    local cfg=dofile(dir.."gameplay_settings.lua")
    cfg.install(function(v) return v end,function() return {Create=row} end)
    tick()
    return cfg
end
local legacy=assert(io.open(arg[1].."/settings.ini","w"))
legacy:write("keep=off\ndebug=on\n")
legacy:close()
local cfg=loadSettings()
assert(#a.rows==3 and #b.rows==3,"expected three settings")
local function check(p,n,i)
    local sw=p.rows[n].W_IRR_Setting_Switcher
    assert(sw.index==i and sw.buttons[i+1].bIsSelected and not sw.buttons[2-i].bIsSelected,"selection "..n)
end
local function click(p,n,i)
    local r=p.rows[n]
    r.hover=true
    r.W_IRR_Setting_Switcher:SetSwitcherIndex(i)
    tick()
    r.hover=false
end
check(a,1,0)
click(a,2,1)
assert(not cfg.on(2))
check(b,2,1)
local sw=a.rows[2].W_IRR_Setting_Switcher
sw.buttons[2].bIsSelected=false
tick()
check(a,2,1)
sw.index=-1
sw.buttons[1].bIsSelected=true
tick()
check(a,2,1)
sw:SetupSwitchers()
sw:SetSwitcherIndex(0)
tick()
check(a,2,1)
a.visible=false
sw:SetSwitcherIndex(0)
tick()
assert(not cfg.on(2))
a.visible=true
tick()
check(a,2,1)
local descriptions={}
for _,r in ipairs(a.rows) do
    r.hover=true
    tick()
    assert(a.info and #a.info>15 and not descriptions[a.info])
    descriptions[a.info]=true
    r.hover=false
    tick()
    assert(not a.info)
end
a.rows[1].hover=true
tick()
a.WB_SettingInfo={["Setting Ref"]=a.ToggleStaminaAndHealth}
a.info="native help"
a.rows[1].hover=false
tick()
assert(a.info=="native help")
a.WB_SettingInfo=nil
a.visible=false
tick()
click(b,2,0)
a.visible=true
tick()
check(a,2,0)
click(a,2,1)
a.rows[2].W_IRR_Setting_Switcher.buttons={}
tick()
check(a,2,1)
click(a,3,0)
click(a,1,1)
tick()
assert(not a.rows[2].enabled and not cfg.on(1))
a,b=panel(),panel()
cfg=loadSettings()
assert(not cfg.on(1) and not cfg.on(2) and cfg.on(3))
click(a,1,0)
tick()
check(a,2,1)
check(a,3,0)
local saved=assert(io.open(arg[1].."/settings.ini"))
assert(saved:read("*a"):gsub("\r","")=="enabled=on\npoint=off\nreverse=on\n")
saved:close()
-- A crash between removing the old file and renaming leaves only the .tmp.
local ini=arg[1].."/settings.ini"
assert(not io.open(ini..".tmp"),"temporary file left behind")
assert(os.rename(ini,ini..".tmp"))
a,b=panel(),panel()
cfg=loadSettings()
assert(cfg.on(1) and not cfg.on(2) and cfg.on(3),"recover from .tmp")
-- An interrupted write must not override the intact file.
local whole=assert(io.open(ini,"w"))
whole:write("enabled=on\npoint=on\nreverse=off\n")
whole:close()
cfg=loadSettings()
assert(cfg.on(2) and not cfg.on(3),"main file wins")
print("Settings persistence, selection and hover tests passed")
