-- SPDX-License-Identifier: GPL-3.0-only
-- Shared read-only slot indicator. No actions, key bindings or saved settings.
local _, addon = ...
local public = addon.Templates.Public
local Trinket = {}
addon.Trinket = Trinket

local SLOT = 13
local function ready()
    if public(UnitAffectingCombat("player"),"boolean") ~= true
        or public(UnitIsDeadOrGhost("player"),"boolean") ~= false
        or public(UnitExists("target"),"boolean") ~= true
        or public(UnitCanAttack("player","target"),"boolean") ~= true
        or public(UnitIsDeadOrGhost("target"),"boolean") ~= false then return false end
    -- SpellIsTargeting can return nil when there is no targeting cursor.
    local targeting = SpellIsTargeting()
    if GetCurrentKeyBoardFocus() or (GameMenuFrame and GameMenuFrame:IsShown())
        or (type(targeting) ~= "nil" and public(targeting,"boolean") ~= false) then return false end

    local id = public(GetInventoryItemID("player",SLOT),"number")
    if not id or id <= 0 then return false end
    -- An equipped passive item may have a proc. Require an actual use spell.
    local _, spellID = C_Item.GetItemSpell(id)
    spellID = public(spellID,"number")
    if not spellID or spellID <= 0 then return false end
    local usable, noMana = C_Item.IsUsableItem(id)
    if public(usable,"boolean") ~= true or public(noMana,"boolean") ~= false then return false end
    local ranged = public(C_Item.ItemHasRange(id),"boolean")
    if ranged == nil or (ranged and public(C_Item.IsItemInRange(id,"target"),"boolean") ~= true) then
        return false
    end

    -- Check the equipped slot, including equip / shared lockouts. If the
    -- native cooldown is unreadable, never infer readiness from elapsed time.
    local start, duration, enabled = GetInventoryItemCooldown("player",SLOT)
    return (public(enabled,"number") == 1 or public(enabled,"boolean") == true)
        and public(start,"number") == 0 and public(duration,"number") == 0
end

function Trinket.Attach(panel)
    -- A fixed reader cell in the spare header area on all eight panels.
    local cell = CreateFrame("Frame",nil,panel)
    -- Attach may run on a visible or a still-hidden owner. Force a single
    -- OnShow when both are ready so the first frame gets event handlers.
    cell:Hide()
    cell:SetPoint("TOPLEFT",panel,"TOPLEFT",454,-1)
    cell:SetSize(42,18)
    cell:EnableMouse(false)
    local bg = cell:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0,0,0,1)
    local text = cell:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
    text:SetAllPoints(); text:SetWordWrap(false)
    text:SetJustifyH("CENTER"); text:SetJustifyV("MIDDLE")
    local face, _, flags = text:GetFont()
    if face then text:SetFont(face,16,flags) end
    text:SetTextColor(1,1,1,1)
    local label = cell:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetPoint("RIGHT",cell,"LEFT",-4,0)
    label:SetText("主动")
    cell:SetAlpha(0)
    local elapsed, lit = 0, false
    local function paint(show)
        if show ~= lit then
            lit = show
            text:SetText(show and "13" or "")
            cell:SetAlpha(show and 1 or 0)
        end
    end
    local function refresh()
        elapsed = 0
        -- The legacy Priest panel can shrink to 436 for unconfigured specs.
        local ok, result = pcall(ready)
        paint(ok and result == true and panel:GetWidth() >= 496)
    end
    cell:SetScript("OnShow",function()
        cell:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        cell:RegisterEvent("PLAYER_TARGET_CHANGED")
        cell:RegisterEvent("BAG_UPDATE_COOLDOWN")
        cell:RegisterEvent("PLAYER_REGEN_DISABLED")
        cell:RegisterEvent("PLAYER_REGEN_ENABLED")
        refresh()
    end)
    cell:SetScript("OnHide",function()
        cell:UnregisterAllEvents()
        paint(false)
    end)
    cell:SetScript("OnEvent",refresh)
    cell:SetScript("OnUpdate",function(_,dt)
        elapsed = elapsed + dt
        if elapsed >= .10 then refresh() end
    end)
    cell:Show()
end
