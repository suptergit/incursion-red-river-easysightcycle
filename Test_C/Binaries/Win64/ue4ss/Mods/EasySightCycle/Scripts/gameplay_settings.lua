-- EasySightCycle 0.1.3 | suptergit | Implementation by Codex
local dir = assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local path = dir .. "../settings.ini"
local settings, choices, options = {}, {}, {}
local keys = {"enabled","point","reverse","keep","debug"}
local labels = {"Enable EasySightCycle","Include Point Shooting","Reverse Cycle Direction",
                "Keep Original Keybindings","Debug Logging"}
local descriptions = {
    "Cycle through optics, magnification levels and point shooting using the existing zoom controls while aiming. Turn off to restore normal controls.",
    "Zoom out past the last optic to enter point shooting. Turn off to stop at the last optic.",
    "Swap the directions of zoom in and zoom out while aiming.",
    "Keep the separate Cycle Sights and Point Shooting controls available while aiming.",
    "Write detected inputs and sight changes to UE4SS.log for troubleshooting.",
}
local stringsEN = {sectionLabel="EasySightCycle",on="On",off="Off"}
for i,key in ipairs(keys) do
    stringsEN[key] = labels[i]
    options[i] = {key=key, ids={"on","off"}, labels={key,"on","off"}}
end
local function read(name)
    local file = io.open(name,"r")
    if not file then return end
    for line in file:lines() do
        local key,value = line:match("^(%w+)=(%w+)%s*$")
        for i,k in ipairs(keys) do
            if key == k and (value=="on" or value=="off") then choices[i]=value end
        end
    end
    file:close()
end
read(dir.."defaults.ini")
read(path)
function settings.on(i) return choices[i]=="on" end
local function saveChoices()
    local lines = {}
    for i,k in ipairs(keys) do lines[i] = k.."="..choices[i].."\n" end
    local file, err = io.open(path,"w")
    if not file then return nil,err end
    local written, writeError = file:write(table.concat(lines))
    local closed, closeError = file:close()
    return written and closed, writeError or closeError
end
function settings.install(asObject, defaultObject)
    local UEHelpers = require("UEHelpers")
    local recordsByPanel, panels = {}, {}
    local initialized
    local library
    local lastError

    -- A rebuilt switcher can retain CurrentIndex while losing both highlights.
    -- SetSwitcherIndex alone can then be a no-op. Repair the visible buttons too.
    local function selectMode(record, selected)
        local sw = record.switcher
        local index = selected == "on" and 0 or 1
        sw.DefaultIndex = index
        sw:SetSwitcherIndex(index)
        for i=0,1 do
            local button = asObject(sw:GetSwitcherRefByIndex(i))
            if button and button.bIsSelected ~= (i == index) then
                button:SetIsSelected(i == index, true)
            end
        end
        record.selected = selected
    end

    local function syncSelection(record, restore, editable)
        local sw = record.switcher
        if sw:GetSwitcherCount() ~= 2 then return end
        local first = asObject(sw:GetSwitcherRefByIndex(0))
        local second = asObject(sw:GetSwitcherRefByIndex(1))
        if not first or not second then return end
        -- The engine may recreate both buttons without changing their count.
        local a,b = first:GetAddress(),second:GetAddress()
        if record.first ~= a or record.second ~= b then
            restore = true
            record.first,record.second = a,b
        end
        local index = sw:GetActiveSwitcherIndex()
        local value = record.option.ids[index + 1]
        local valid = value and first.bIsSelected == (index == 0)
                            and second.bIsSelected == (index == 1)
        local saved = choices[record.index]
        if restore or not valid or not editable then
            if not valid or value ~= saved or record.selected ~= saved then selectMode(record, saved) end
        elseif value ~= record.selected then
            record.selected = value
            sw.DefaultIndex = index
            return value
        end
    end

    local function hover(panel, records, row)
        if records.hovered == row then return end
        local old = asObject(records.hovered)
        records.hovered = row
        if row then
            local ok = pcall(function() panel:OnSettingBarHovered(true, row) end)
            if not ok then row:SetToolTipText(row.DescriptionText) end
        elseif old then
            -- A native row may already own the shared info box.
            local info = asObject(panel.WB_SettingInfo)
            local owner = info and asObject(info["Setting Ref"])
            if not owner or owner:GetAddress() == old:GetAddress() then
                pcall(function() panel:OnSettingBarHovered(false, old) end)
            end
        end
    end

    local function configure(record, strings)
        local option = record.option
        local buttons = {}
        for index, id in ipairs(option.ids) do
            buttons[index] = {
                ButtonType = record.buttonType,
                ButtonClass = record.buttonClass,
                ID = FName(id),
                Text = FText(strings[option.labels[index + 1]]),
                bEnabled = true,
            }
        end
        local switcher = record.switcher
        switcher.DefaultIndex = choices[record.index] == option.ids[1] and 0 or 1
        switcher.SwitchersSetup = buttons
        switcher:SetupSwitchers()
        selectMode(record, choices[record.index])
        record.row.Title = FText(strings[option.labels[1]])
        record.row.LabelText:SetText(record.row.Title)
        local descriptor = record.row.SettingDescriptor
        if descriptor then
            descriptor.OverrideTitle = FText(labels[record.index])
            descriptor.DescriptionRichText = FText(descriptions[record.index])
            descriptor.bVisible = true
        end
        record.strings = strings
    end

    local function copySlotLayout(slot, source)
        slot:SetPadding(source.Padding)
        slot:SetSize(source.Size)
        slot:SetHorizontalAlignment(source.HorizontalAlignment)
        slot:SetVerticalAlignment(source.VerticalAlignment)
    end

    -- UMG exposes append and remove through reflection. Reattach following rows
    -- with their original slot layout to insert before the next section.
    local function addAfter(parent, template, row, layout)
        local tail = {}
        for index = parent:GetChildIndex(template) + 1, parent:GetChildrenCount() - 1 do
            local child = parent:GetChildAt(index)
            tail[#tail + 1] = {child = child, slot = child.Slot}
        end
        for _, entry in ipairs(tail) do parent:RemoveChild(entry.child) end
        local added = asObject(parent:AddChild(row))
        if added and layout then copySlotLayout(added, layout) end
        for _, entry in ipairs(tail) do
            copySlotLayout(parent:AddChild(entry.child), entry.slot)
        end
        return added
    end

    local function section(panel, parent, lastImmersionRow, owner, records, strings)
        local header = asObject(records.header)
        if not header or not asObject(header:GetParent()) then
            -- The nearest native heading above the stamina row is Immersion Settings.
            -- Reuse its heading class and slot styling without relying on its language.
            for index = parent:GetChildIndex(lastImmersionRow) - 1, 0, -1 do
                local sibling = parent:GetChildAt(index)
                local class = sibling:GetClass()
                if class:GetFName():ToString() == "W_InventorySection_C" then
                    header = asObject(library:Create(panel, class, owner))
                    if header and asObject(header.SectionNameText)
                        and addAfter(parent, lastImmersionRow, header, sibling.Slot) then
                        records.header = header
                    end
                    break
                end
            end
        end
        if not asObject(records.header) or not asObject(records.header:GetParent()) then return lastImmersionRow end
        local label = records.header.SectionNameText
        if label:GetText():ToString() ~= strings.sectionLabel then
            label:SetText(FText(strings.sectionLabel))
        end
        return records.header
    end

    local function rememberPanel(panel)
        if asObject(panel) and not panel:GetFullName():find("Default__", 1, true) then
            panels[panel:GetAddress()] = panel
        end
    end

    if NotifyOnNewObject then
        NotifyOnNewObject(
            "/Game/Blueprints/UICore/Widgets/Settings/WB_GameplaySettings.WB_GameplaySettings_C", rememberPanel)
    end

    local dirty, retrySave = false, 0
    local function update()
        -- Pick up panels that existed before the notification was registered.
        if not initialized then
            initialized = true
            for _, panel in ipairs(FindAllOf("WB_GameplaySettings_C") or {}) do rememberPanel(panel) end
        end

        local strings
        local visited, changed = {}, {}

        for address, panel in pairs(panels) do
            if not asObject(panel) then
                panels[address] = nil
            else
                local template = asObject(panel.ToggleStaminaAndHealth)
                local parent = template and asObject(template:GetParent())
                local owner = asObject(panel:GetOwningPlayer()) or asObject(UEHelpers.GetPlayerController())
                if parent and owner then
                    library = library or defaultObject("/Script/UMG.WidgetBlueprintLibrary")
                    strings = strings or stringsEN
                    visited[address] = true
                    local records = recordsByPanel[address] or {options = {}}
                    recordsByPanel[address] = records
                    local visible = panel:IsVisible()
                    local reopened = visible and not records.visible
                    records.visible = visible
                    local hovered
                    local anchor = section(panel, parent, template, owner, records, strings)
                    for index, option in ipairs(options) do
                        local record = records.options[index]
                        if not record or not asObject(record.row) or not asObject(record.row:GetParent()) then
                            record = nil
                            local setup = template.W_IRR_Setting_Switcher.SwitchersSetup
                            local style = #setup > 0 and setup[1]
                            local model = template
                            local row = style and asObject(library:Create(panel, model:GetClass(), owner))
                            if row then
                                row.BarType = model.BarType
                                row.LabelContainerWidth = template.LabelContainerWidth
                                row.DescriptionText = FText(descriptions[index])
                                if addAfter(parent, anchor, row) then
                                    row.TypeSwitcher:SetActiveWidgetIndex(model.TypeSwitcher:GetActiveWidgetIndex())
                                    record = {row = row, switcher = row.W_IRR_Setting_Switcher,
                                        buttonType = style and style.ButtonType, buttonClass = style and style.ButtonClass,
                                        option = option, index = index}
                                    records.options[index] = record
                                end
                            end
                        end
                        if record then
                            anchor = record.row
                            local editable = index == 1 or settings.on(1)
                            if record.enabled ~= editable then
                                record.row:SetIsEnabled(editable)
                                record.enabled = editable
                            end
                            if visible then
                                local current = asObject(record.row.W_IRR_Setting_Switcher)
                                if current and (not asObject(record.switcher) or current:GetAddress() ~= record.switcher:GetAddress()) then
                                    record.switcher, record.strings = current, nil
                                end
                                local rebuilt = record.strings ~= strings or record.switcher:GetSwitcherCount() ~= 2
                                if rebuilt then configure(record, strings) end
                                local label = labels[index]
                                if record.row.LabelText:GetText():ToString() ~= label then
                                    record.row.LabelText:SetText(FText(label))
                                end
                                local value = syncSelection(record, reopened or rebuilt, editable)
                                if value then changed[index] = value end
                                if record.row:IsHovered() then hovered = record.row end
                            end
                        end
                    end
                    hover(panel, records, hovered)
                end
            end
        end

        -- The game can keep multiple settings panels alive. Save a player change
        -- once, then synchronize any other panel instances.
        if next(changed) then
            for index, selected in pairs(changed) do choices[index] = selected end
            dirty, retrySave = true, 0
            for address, records in pairs(recordsByPanel) do
                if visited[address] and records.visible then
                    for index, record in pairs(records.options) do
                        if record.selected ~= choices[index] then selectMode(record, choices[index]) end
                    end
                end
            end
        end
        if dirty and retrySave <= 0 then
            local ok, err = saveChoices()
            if ok then
                dirty = false
            else
                retrySave = 50
                if err ~= lastError then print("[EasySightCycle] Failed to save settings: "..tostring(err).."\n") end
                lastError = err
            end
        end
        retrySave = math.max(0, retrySave - 1)
        for address in pairs(recordsByPanel) do
            if not visited[address] then recordsByPanel[address] = nil end
        end
    end

    LoopInGameThreadWithDelay(80, function()
        local ok, err = xpcall(update, debug.traceback)
        if settings.on(5) and not ok and err ~= lastError then
            lastError = err
            print("[EasySightCycle] Gameplay settings unavailable: " .. tostring(err) .. "\n")
        end
    end)
end

return settings
