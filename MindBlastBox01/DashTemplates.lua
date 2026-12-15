-- SPDX-License-Identifier: GPL-3.0-only
-- One addon, one existing Dash shell. Selection changes require an out-of-combat reload.
local _, addon = ...
local Templates = {profiles={
    shadow={specID=258, class="PRIEST", label="暗牧", layout="SHADOW-L17-BUFFS"},
    demonology={specID=266, class="WARLOCK", label="恶魔术", layout="DEMO-L5-BUFFS", height=306},
}}
addon.Templates = Templates

function Templates.Public(value, expected)
    if type(value) ~= expected or type(issecretvalue) ~= "function" then return nil end
    local ok, secret = pcall(issecretvalue, value)
    if not ok or type(secret) ~= "boolean" or secret then return nil end
    return value
end

-- A missing duration object alone is not evidence of a ready cooldown.
-- Inspect only public numeric zeroes; secret/missing values stay unknown.
function Templates.PublicZeroCooldown(info)
    if type(info) ~= "table" then return false end
    local start = Templates.Public(info.startTime,"number")
    local duration = Templates.Public(info.duration,"number")
    return start ~= nil and duration ~= nil and start == 0 and duration == 0
end

function Templates.CurrentClass()
    local ok,class=pcall(function() return Templates.Public(select(2,UnitClass("player")),"string") end)
    if ok then return class end
end

function Templates.CurrentSpec()
    local ok, spec, class = pcall(function()
        local index = Templates.Public(C_SpecializationInfo.GetSpecialization(), "number")
        if not index then return end
        return Templates.Public(C_SpecializationInfo.GetSpecializationInfo(index), "number"),
            Templates.Public(select(2, UnitClass("player")), "string")
    end)
    if ok then return spec, class end
end

function Templates.Resolve()
    -- Dedicated reader panels take precedence over any saved legacy layout.
    -- Keep the original selection intact when the player returns to Demonology.
    local specID, className = Templates.CurrentSpec()
    if className=="WARLOCK" and (specID==265 or specID==267) then
        return nil,"WARLOCK_ST_PANEL"
    end
    local db = type(MindBlastBox01DB) == "table" and MindBlastBox01DB.dash
    local selected = type(db) == "table" and db.template or nil
    -- An explicit choice is a display layout, independent of the current spec.
    -- Only the optional auto mode follows specialization changes.
    if selected ~= nil and selected ~= "auto" then
        local profile=Templates.profiles[selected]
        if not profile then return nil,"INVALID_SELECTION" end
        local class=Templates.CurrentClass()
        if not class then return nil,"CLASS_UNCONFIRMED" end
        if class~=profile.class then return nil,"INVALID_SELECTION_FOR_CLASS" end
        return selected,"MANUAL_SELECTION"
    end
    local spec, class = Templates.CurrentSpec()
    if not spec or not class then return nil, "SPEC_UNCONFIRMED" end
    if selected == nil then
        if class == "WARLOCK" then return "demonology", "DEFAULT_LAYOUT" end
        if class == "PRIEST" then return "shadow", "DEFAULT_LAYOUT" end
        return nil, "NO_DEFAULT_LAYOUT"
    end
    for key, profile in pairs(Templates.profiles) do
        if profile.specID == spec and profile.class == class then return key,"SPEC_CONFIRMED" end
    end
    return nil, "SPEC_NOT_CONFIGURED"
end

function Templates.Choose(selected)
    if InCombatLockdown() then return false, "请脱战后切换模板。" end
    if selected ~= "auto" and not Templates.profiles[selected] then return false, "模板名无效。" end
    local db = type(MindBlastBox01DB) == "table" and MindBlastBox01DB.dash
    if type(db) ~= "table" then return false, "设置尚未加载。" end
    if selected~="auto" then
        local class=Templates.CurrentClass()
        if not class then return false,"职业未确认，尚未更改模板。" end
        if class~=Templates.profiles[selected].class then return false,"当前职业不能使用这套模板；同职业可跨专精手动选择。" end
    end
    local previous = db.template
    db.template = selected
    local ok = pcall(ReloadUI)
    if not ok then db.template = previous; return false, "请求重载时发生异常，已恢复原选择。" end
    return true, "已选择模板并请求重载界面。"
end

function Templates.AddSettings(panel)
    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", 20, -486)
    label:SetText("显示模板（应用后重载界面）")
    for i, choice in ipairs({{key="auto",label="自动"},{key="shadow",label="暗牧"},{key="demonology",label="恶魔术"}}) do
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        button:SetSize(120, 28); button:SetPoint("TOPLEFT", 20+(i-1)*130, -516)
        button:SetText(choice.label)
        button:SetScript("OnClick", function()
            local _, message = Templates.Choose(choice.key)
            print("|cff66ccff[DASH]|r " .. message)
        end)
    end
    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 20, -554)
    help:SetText("手动模板可跨同职业的专精，不能跨职业；“自动”才跟随专精。")
end

SLASH_DASHTEMPLATE1 = "/dashtemplate"
SlashCmdList.DASHTEMPLATE = function(text)
    local selected = (text or ""):match("^%s*(.-)%s*$")
    if selected == "" then
        local key, reason = Templates.Resolve()
        print("|cff66ccff[DASH]|r 模板=" .. (key or reason) ..
            "；/dashconfig可选择；/dashtemplate auto|shadow|demonology 应用并重载。")
        return
    end
    local _, message = Templates.Choose(selected)
    print("|cff66ccff[DASH]|r " .. message)
end
