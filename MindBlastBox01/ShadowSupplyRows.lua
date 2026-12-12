-- SPDX-License-Identifier: GPL-3.0-only
-- Fixed main-panel native sinks. Registration health never means aura presence.
local _, addon = ...
local Templates = addon.Templates
local Rows = {layoutId="SHADOW-L17-BUFFS"}
addon.ShadowSupplyRows = Rows
Rows.wireFields = {"D4.presence","D4.seconds","D5.presence","D5.seconds"}
local DEFINITIONS = {
    {key="dash_shadow_main_crushing_void",id=1279437,name="碾压虚空",row=4,top=140},
    {key="dash_shadow_main_void_volley",id=1242171,name="虚空齐射",row=5,top=178},
}
local TOKENS = {
    CONTEXT_UNKNOWN="?",CONTAINER_ERROR="!",REGISTRATION_ERROR="R!",
    REGISTRATION_UNCONFIRMED="R?",INIT_PENDING="I?",INIT_DEFERRED_COMBAT="C?",
    INIT_FAILED="I!",REFRESH_ERROR="E!",INITIALIZED="",
}
local BACKDROP = {bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}

local function publicFrame(value)
    local kind=type(value)
    if kind~="table" and kind~="userdata" then return nil end
    return Templates.Public(value,kind)
end

local function smallFont(font,size)
    local path,_,flags=font:GetFont()
    path,flags=Templates.Public(path,"string"),Templates.Public(flags,"string")
    if path then font:SetFont(path,size,flags) end
end

function Rows:Paint(slot)
    local health
    if not self.contextValid then health="CONTEXT_UNKNOWN"
    elseif not self.containerReady then health="CONTAINER_ERROR"
    elseif slot.registrationError then health=slot.registrationError
    elseif not slot.registered then health="REGISTRATION_UNCONFIRMED"
    elseif slot.initState~="INITIALIZED" then health=slot.initState or "INIT_PENDING"
    elseif self.refreshError then health="REFRESH_ERROR"
    else health="INITIALIZED" end
    slot.health=health
    if slot.mask then slot.mask:SetAlpha(health=="INITIALIZED" and 0 or 1) end
    if slot.status then slot.status:SetText(TOKENS[health]) end
end

function Rows:PaintAll()
    for _,slot in ipairs(self.slots or {}) do self:Paint(slot) end
end

function Rows:Initialize(slot,button)
    if slot.initState=="INITIALIZED" or slot.initState=="INIT_FAILED" then return end
    -- Native callbacks may arrive during combat: return before even reading
    -- native geometry or constructing an icon/font, as in ShadowValidation.
    if InCombatLockdown() then
        slot.initState="INIT_DEFERRED_COMBAT";self:Paint(slot);return
    end
    local initialized=pcall(function()
        assert(publicFrame(button),"PUBLIC_AURA_FRAME_UNCONFIRMED")
        button:SetSize(134,34);button:SetAllPoints(slot.host)
        local icon=button:CreateTexture(nil,"ARTWORK")
        icon:SetSize(30,30);icon:SetPoint("LEFT",4,0);button:SetIcon(icon)
        local name=button:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        name:SetPoint("LEFT",icon,"RIGHT",4,0);name:SetPoint("RIGHT",button,"RIGHT",-48,0)
        name:SetJustifyH("LEFT");name:SetWordWrap(false);smallFont(name,9)
        button:SetSpellName(name)
        local duration=button:CreateFontString(nil,"OVERLAY",self.numberTemplate)
        duration:SetPoint("CENTER",slot.cell,"CENTER");duration:SetJustifyH("CENTER")
        local formatter=C_StringUtil.CreateNumericRuleFormatter()
        formatter:SetBreakpoints({{threshold=0,format="%d",step=1,rounding=Enum.NumericRuleFormatRounding.Up}})
        button:SetDurationText(duration,{textFormatter=formatter})
    end)
    slot.initState=initialized and "INITIALIZED" or "INIT_FAILED"
    self:Paint(slot)
end

function Rows:Context()
    local ok,spec,class=pcall(Templates.CurrentSpec)
    local selectedOK,selected=pcall(Templates.Resolve)
    self.contextValid=ok and selectedOK and spec==258 and class=="PRIEST" and selected=="shadow"
    -- Known non-Shadow contexts follow the existing D-column visibility.
    -- Unconfirmed contexts retain a masked row, never a healthy empty slot.
    self.rowsVisible=not ((selectedOK and selected~=nil and selected~="shadow") or
        (ok and spec and spec~=0 and spec~=258))
end

function Rows:Refresh()
    if not self.window then return end
    if InCombatLockdown() then self.contextValid=false;self:PaintAll();return end
    self:Context()
    for _,slot in ipairs(self.slots) do
        if self.rowsVisible then slot.host:Show() else slot.host:Hide() end
    end
    if self.containerReady then
        if self.contextValid then
            for _,slot in ipairs(self.slots) do
                if slot.registered and slot.initState=="INIT_DEFERRED_COMBAT" then
                    self:Initialize(slot,slot.button)
                end
            end
        end
        self.refreshError=not pcall(function()
            self.container:SetEnabled(self.contextValid and true or false)
            self.container:UpdateAllAuras()
        end)
    end
    self:PaintAll()
end

function Rows:Build(window,numberTemplate)
    if self.window or InCombatLockdown() then return false end
    self.window,self.numberTemplate,self.slots=window,numberTemplate,{}
    for _,definition in ipairs(DEFINITIONS) do
        local slot={key=definition.key,id=definition.id,name=definition.name,row=definition.row,
                    initState="INIT_PENDING"}
        self.slots[#self.slots+1]=slot
        local host=CreateFrame("Frame",nil,window,"BackdropTemplate")
        slot.host=host
        host:SetSize(134,34);host:SetPoint("TOPLEFT",window,"TOPLEFT",436,-definition.top)
        host:SetBackdrop(BACKDROP);host:SetBackdropColor(0.02,0.02,0.02,1)
        local cell=CreateFrame("Frame",nil,host,"BackdropTemplate")
        slot.cell=cell
        cell:SetSize(42,30);cell:SetPoint("RIGHT",host,"RIGHT",-2,0)
        cell:SetBackdrop(BACKDROP);cell:SetBackdropColor(0.02,0.02,0.02,1)
        local border=CreateFrame("Frame",nil,host,"BackdropTemplate")
        border:SetAllPoints(host);border:SetBackdrop(BACKDROP);border:SetBackdropColor(0,0,0,0)
        border:SetFrameStrata("DIALOG");border:EnableMouse(false)
        local mask=CreateFrame("Frame",nil,host,"BackdropTemplate")
        slot.mask=mask
        mask:SetAllPoints(host);mask:SetBackdrop(BACKDROP);mask:SetBackdropColor(0.02,0.02,0.02,1)
        mask:SetFrameStrata("DIALOG");mask:EnableMouse(false);mask:SetAlpha(1)
        local expected=mask:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        expected:SetPoint("LEFT",host,"LEFT",38,0);expected:SetWidth(48)
        expected:SetWordWrap(false);smallFont(expected,9);expected:SetText(slot.name.."?")
        local unknown=mask:CreateFontString(nil,"OVERLAY",numberTemplate)
        unknown:SetPoint("CENTER",cell,"CENTER");unknown:SetText("?")
        local healthHost=CreateFrame("Frame",nil,host)
        healthHost:SetAllPoints(host);healthHost:SetFrameStrata("DIALOG");healthHost:EnableMouse(false)
        local status=healthHost:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        slot.status=status
        status:SetPoint("BOTTOMLEFT",host,"BOTTOMLEFT",38,2);smallFont(status,7)
        status:SetTextColor(1,0.3,0.3);status:SetText("I?")
    end
    local created=pcall(function()
        local loaded=C_AddOns.LoadAddOn("Blizzard_AuraContainer")
        if loaded~=true and not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
            error("AURA_ADDON_UNAVAILABLE")
        end
        local container=CreateFrame("AuraContainer",nil,window,"CustomAuraContainerTemplate")
        self.container=container
        container:SetPoint("TOPLEFT",window,"TOPLEFT");container:SetSize(1,1)
        container:SetEnabled(false);container:SetUnit("player")
    end)
    self.containerReady=created
    if created then
        for _,slot in ipairs(self.slots) do
            local ok,result=pcall(function()
                return publicFrame(self.container:AddAuraSlot(slot.key,"HELPFUL",{
                    candidateFilters={includeSpellIDs={[slot.id]=true},excludeSpellIDs={}},
                    initializeFrame=function(button) self:Initialize(slot,button) end,
                }))
            end)
            slot.registered=ok and result~=nil
            if slot.registered then slot.button=result
            else slot.registrationError=ok and "REGISTRATION_UNCONFIRMED" or "REGISTRATION_ERROR" end
        end
    end
    local watch=CreateFrame("Frame",nil,window)
    self.watch=watch
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_ENABLED"}) do
        watch:RegisterEvent(event)
    end
    watch:SetScript("OnEvent",function() self:Refresh() end)
    self:Refresh()
    return true
end

function Rows:Report()
    for _,slot in ipairs(self.slots or {}) do
        print("[Dash01 D"..slot.row.."] id="..slot.id.." health="..tostring(slot.health).."; match=UNKNOWN")
    end
end
