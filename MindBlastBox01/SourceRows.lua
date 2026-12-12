-- SPDX-License-Identifier: GPL-3.0-only
-- Main-panel current-ID/K-current/U/P native sinks. No eligibility.
-- Default on after a verified shell, no source-value/mode persistence or secret/UI-value readback.
-- Only self-owned frame level is read at out-of-combat construction.
local _, addon = ...
local Templates = addon.Templates
local Sources = {}
addon.SourceRows = Sources
Sources.wireFields = {
    "S1.current_id","S1.k_current","S1.usable","S1.no_power",
    "S2.current_id","S2.k_current","S2.usable","S2.no_power",
    "S3.current_id","S3.k_current","S3.usable","S3.no_power",
}
local PROFILES = {
    shadow={class="PRIEST",spec=258,layout="SHADOW-L18-SOURCES",ids={10060,228260,335467}},
    demonology={class="WARLOCK",spec=266,layout="DEMO-L6-SOURCES",ids={1276452,105174,265187}},
}
local COLUMNS = {{x=0,width=64},{x=64,width=20},{x=84,width=20},{x=104,width=20}}
local BOTTOMS = {66,38,10}
local BACKDROP = {bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}
local function message(text) print("|cff66ccff[Dash 来源区]|r " .. text) end
local function public(value,kind) return Templates.Public(value,kind) end

-- Byte-preserved scalar/boolean sink helpers from the reviewed MergedValidation.
local function scalarForSink(value,expected)
    local ok,kind=pcall(type,value)
    if not ok then return false end
    if kind==expected then return true end
    if kind~="secret" then return false end
    -- Only scalar sinks try opaque secrets; ID/container/Duration gates stay strict.
    local checked,secret=pcall(function()
        return public(issecretvalue(value),"boolean")
    end)
    return checked and secret==true
end
local function resetBoolean(cell,text)
    cell.yes:SetAlpha(0); cell.no:SetAlpha(0)
    cell.unknown:SetText(text or "?"); cell.unknown:SetAlpha(1)
end
local function boolean(cell,value)
    resetBoolean(cell)
    if not scalarForSink(value,"boolean") then return end
    -- The native sinks consume the boolean unchanged, including secret bools.
    local ok=pcall(function()
        cell.yes:SetAlphaFromBoolean(value,1,0)
        cell.no:SetAlphaFromBoolean(value,0,1)
        cell.unknown:SetAlpha(0)
    end)
    if not ok then resetBoolean(cell) end
end

local function font(parent,size,text)
    local value=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    assert(public(STANDARD_TEXT_FONT,"string"),"SOURCE_FONT_UNCONFIRMED")
    assert(value:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE"),"SOURCE_FONT_FAILED")
    value:SetAllPoints(parent);value:SetJustifyH("CENTER");value:SetJustifyV("MIDDLE")
    value:SetWordWrap(false);value:SetTextColor(1,1,1,1);value:SetText(text or "?")
    return value
end
local function cell(parent,column)
    local value=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    value:SetSize(column.width,24);value:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",column.x,0)
    value:SetBackdrop(BACKDROP);value:SetBackdropColor(0.02,0.02,0.02,1)
    value:EnableMouse(false)
    return value
end
local function flag(parent)
    local value={yes=font(parent,14,"1"),no=font(parent,14,"0"),unknown=font(parent,14,"?")}
    resetBoolean(value)
    return value
end

function Sources:ClearRow(row)
    -- A failed construction can stop between any two self-owned cells.
    if row.mask then row.mask:SetAlpha(1) end
    if row.current then row.current:SetText("?") end
    if row.known then resetBoolean(row.known) end
    if row.usable then resetBoolean(row.usable) end
    if row.noPower then resetBoolean(row.noPower) end
end
-- Optional timing cells in column C. Hide the native clock on the same
-- invalidations as the other readings, including specialization changes.
local function bindMadnessClock(self,cellFrame)
    local container=CreateFrame("AuraContainer",nil,cellFrame,"CustomAuraContainerTemplate")
    container:SetAlpha(0)
    container:SetAllPoints(cellFrame)
    local formatter=C_StringUtil.CreateNumericRuleFormatter()
    formatter:SetBreakpoints({{threshold=0,format="%.2f",step=0.01,rounding=Enum.NumericRuleFormatRounding.Nearest}})
    local function initialize(button)
        if self.clockReady then return end
        if InCombatLockdown() then
            self.finishClock=function() initialize(button) end
            return
        end
        self.finishClock=nil
        self.clockReady=pcall(function()
            button:SetAllPoints(cellFrame)
            local clock=font(button,14,"")
            button:SetDurationText(clock,{textFormatter=formatter})
        end)
    end
    container:AddAuraSlot("ryogeese_madness_seconds","HARMFUL|PLAYER",{
        candidateFilters={includeSpellIDs={[335467]=true},excludeSpellIDs={}},
        initializeFrame=initialize,
    })
    container:SetUnit("target")
    container:UpdateAllAuras()
    self.madnessClock=container
end

function Sources:Clear()
    if self.timingID then self.timingID:SetText("?") end
    if self.meleeHaste then self.meleeHaste:SetText("?") end
    if self.spellHaste then self.spellHaste:SetText("?") end
    if self.seconds then self.seconds:SetText("?") end
    if self.madnessClock then self.madnessClock:SetAlpha(0) end
    for _,row in ipairs(self.rows or {}) do self:ClearRow(row) end
end

function Sources:Context()
    local selectedOK,selected=pcall(Templates.Resolve)
    local specOK,spec,class=pcall(Templates.CurrentSpec)
    local profile=PROFILES[self.boundTemplate]
    if selectedOK and specOK and profile and selected==self.boundTemplate and
        spec==profile.spec and class==profile.class then return profile end
end

function Sources:Sample(row,baseID)
    -- The same reviewed override -> current-ID K/U/P query order. Never query
    -- a guessed base ID after an unknown/secret current ID.
    local id
    local ok=pcall(function() id=public(C_Spell.GetOverrideSpell(baseID,0,true,0),"number") end)
    if not (ok and id and id>0 and id%1==0) then return end
    row.current:SetFormattedText("%.0f",id)
    local knownOK,known=pcall(function() return C_SpellBook.IsSpellKnown(id) end)
    if knownOK then boolean(row.known,known) end
    local usableOK,usable,noPower=pcall(function() return C_Spell.IsSpellUsable(id) end)
    if usableOK then boolean(row.usable,usable);boolean(row.noPower,noPower) end
    row.mask:SetAlpha(0)
end

function Sources:Refresh()
    if not self.enabled or not self.ready then return false end
    -- Clear before any context/API work; errors cannot preserve a prior 1/ID.
    self:Clear()
    local profile=self:Context()
    if not profile then return false end
    self.timingID:SetText("217")
    pcall(function() self.meleeHaste:SetFormattedText("%.2f",GetMeleeHaste()) end)
    pcall(function() self.spellHaste:SetFormattedText("%.2f",UnitSpellHaste("player")) end)
    if self.boundTemplate=="shadow" then
        -- The aura-owned text hides with the matching target aura.
        if self.madnessClock and self.finishClock and not InCombatLockdown() then
            self.finishClock()
            if not pcall(self.madnessClock.UpdateAllAuras,self.madnessClock) then self.clockReady=false end
        end
        if self.madnessClock and self.clockReady then
            self.seconds:SetText("")
            self.madnessClock:SetAlpha(1)
        end
    else
        pcall(function()
            local duration=C_Spell.GetSpellCooldownDuration(265187,true)
            if duration then self.seconds:SetFormattedText("%.2f",duration:GetRemainingDuration()) end
        end)
    end
    for index,row in ipairs(self.rows) do
        local ok=pcall(self.Sample,self,row,profile.ids[index])
        if not ok then self:ClearRow(row) end
    end
    return true
end

function Sources:Build()
    if self.failed then return false end
    if self.ready then return true end
    if InCombatLockdown() or not self.window then return false end
    -- A partial build is hidden and latched until reload; no duplicate frames.
    self.failed=true;self.rows={}
    local ok=pcall(function()
        local root=CreateFrame("Frame",nil,self.window)
        self.root=root;root:Hide();root:SetAllPoints(self.window);root:EnableMouse(false)
        local function timingRow(bottom,title)
            local host=CreateFrame("Frame",nil,root)
            host:SetPoint("BOTTOMLEFT",root,"BOTTOMLEFT",292,bottom);host:SetSize(136,24)
            font(cell(host,{x=0,width=76}),12,title)
            local value=cell(host,{x=76,width=56})
            return font(value,14,"?"),value
        end
        self.timingID=timingRow(96,"计时版本")
        self.meleeHaste=timingRow(152,"近战急速 %")
        self.spellHaste=timingRow(124,"法术急速 %")
        local secondsCell
        self.seconds,secondsCell=timingRow(40,self.boundTemplate=="shadow" and "癫 秒" or "暴君 秒")
        if self.boundTemplate=="shadow" then pcall(bindMadnessClock,self,secondsCell) end
        for index,bottom in ipairs(BOTTOMS) do
            local host=CreateFrame("Frame",nil,root,"BackdropTemplate")
            host:SetSize(124,24);host:SetPoint("BOTTOMLEFT",self.window,"BOTTOMLEFT",436,bottom)
            host:SetBackdrop(BACKDROP);host:SetBackdropColor(0.02,0.02,0.02,1);host:EnableMouse(false)
            local row={host=host,cells={}}
            self.rows[index]=row
            for column,definition in ipairs(COLUMNS) do row.cells[column]=cell(host,definition) end
            row.current=font(row.cells[1],12,"?")
            row.known=flag(row.cells[2]);row.usable=flag(row.cells[3]);row.noPower=flag(row.cells[4])
            local mask=CreateFrame("Frame",nil,host)
            row.mask=mask;mask:SetAllPoints(host);mask:SetFrameLevel(host:GetFrameLevel()+2);mask:EnableMouse(false)
            -- Four opaque, bordered unknown cells cover stale partial sinks.
            for column,definition in ipairs(COLUMNS) do font(cell(mask,definition),column==1 and 12 or 14,"?") end
            self:ClearRow(row)
        end
        root:SetScript("OnShow",function()
            if not self.opening then self:Refresh() end
        end)
        local watch=CreateFrame("Frame",nil,self.window)
        self.watch=watch
        watch:SetScript("OnUpdate",function(_,elapsed)
            if not self.enabled then return end
            self.elapsed=(self.elapsed or 0)+elapsed
            if not self.refreshPending and self.elapsed<0.5 then return end
            self.refreshPending=false
            self.elapsed=0
            local refreshed=pcall(self.Refresh,self)
            if not refreshed then self:Clear() end
        end)
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_SPECIALIZATION_CHANGED","SPELLS_CHANGED"}) do watch:RegisterEvent(event) end
        -- A client without either optional event retains the regular poll.
        for _,event in ipairs({"SPELL_UPDATE_USABLE","SPELL_UPDATE_COOLDOWN"}) do
            pcall(watch.RegisterEvent,watch,event)
        end
        watch:SetScript("OnEvent",function(_,event,unit)
            if not self.enabled then return end
            if event=="PLAYER_SPECIALIZATION_CHANGED" and public(unit,"string")~="player" then return end
            if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_SPECIALIZATION_CHANGED" then
                self:Clear()
            end
            self.refreshPending=true
        end)
    end)
    if not ok then
        if self.root then pcall(self.root.Hide,self.root) end
        return false
    end
    self.failed=false;self.ready=true
    return true
end

function Sources:Attach(window,template,publishLayout)
    if self.window or InCombatLockdown() then return false end
    if not PROFILES[template] or type(publishLayout)~="function" then return false end
    self.window,self.boundTemplate,self.publishLayout=window,template,publishLayout
    self.autoPending=true
    return true
end

-- Wait for a confirmed specialization, then open only once per UI session.
function Sources:TryDefault()
    if not self.autoPending or InCombatLockdown() or not self:Context() then return end
    self.autoPending=false
    return self:Command("on")
end

function Sources:Command(text)
    if InCombatLockdown() then message("请脱战后切换来源区。");return false end
    local mode=(text or ""):match("^%s*(.-)%s*$")
    if mode=="" then mode="on" end
    if mode~="on" and mode~="off" then message("/dashsources on|off；默认开启，本次切换不保存。");return false end
    if not self.window then message("主仪表盘尚未就绪。");return false end
    self.autoPending=false
    self.refreshPending=false
    if mode=="off" then
        self.enabled=false;self.elapsed=0;self:Clear()
        if self.root then self.root:Hide() end
        self.publishLayout(nil)
        return true
    end
    if not self:Context() then self:Clear();message("专精/手动模板未确认，来源区保持未知。");return false end
    if not self:Build() then message("来源区构造未完成，请重载后重试。");return false end
    self.enabled=true;self.elapsed=0
    local ok=pcall(function()
        self.opening=true;self.root:Show();self.opening=false
        self:Refresh()
        self.publishLayout(PROFILES[self.boundTemplate].layout)
    end)
    if not ok then
        self.opening=false;self.enabled=false;self.failed=true;self:Clear();pcall(self.root.Hide,self.root)
        pcall(self.publishLayout,nil)
        message("来源区显示失败，请重载后重试。");return false
    end
    return true
end

SLASH_DASHSOURCES1="/dashsources"
SlashCmdList.DASHSOURCES=function(text) return Sources:Command(text) end
