-- SPDX-License-Identifier: GPL-3.0-only
-- Two mutually exclusive Evoker panels. Priorities live in the desktop tool.
local _, addon = ...
local public=addon.Templates.Public
local function register(layout)
    local panel, cells, cooldowns, auras
    local positionKey=layout.name:lower().."PanelCenter"
    local spellRows = layout.spells
    local rowBorder = {edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}
    local function outline(frame)
        frame:SetBackdrop(rowBorder)
        frame:SetBackdropBorderColor(.80,.80,.80,1)
    end
    local function number(v) return public(v,"number") end
    local function boolean(v) return public(v,"boolean") end
    local function show(key,value)
        if cells[key].yes then cells[key].yes:SetAlpha(0);cells[key].no:SetAlpha(0);cells[key].text:SetAlpha(1) end
        cells[key].text:SetText(value == nil and "?" or value)
    end
    local function label(parent,text,x,y,width)
        local s=parent:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        s:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);s:SetSize(width,22)
        s:SetJustifyH("LEFT");s:SetWordWrap(false);s:SetText(text)
        return s
    end
    local function override(id)
        return number(C_Spell.GetOverrideSpell(id,0,true,0))
    end
    local function makeCell(key,rect)
        local f=CreateFrame("Frame",nil,panel,"BackdropTemplate")
        f:SetPoint("TOPLEFT",panel,"TOPLEFT",rect[1],-rect[2]);f:SetSize(rect[3],rect[4])
        local bg=f:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.02,.02,.02,1)
        if key~="spec" and key~="version" and key~="zero_reference" and key~="player.input_context" then outline(f) end
        local text=f:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
        text:SetAllPoints();text:SetWordWrap(false);text:SetText("?")
        f.text=text;cells[key]=f
        if key:match("%.available$") then
            for _,kind in ipairs({"yes","no"}) do
                local value=f:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
                value:SetAllPoints();value:SetText(kind=="yes" and "1" or "0")
                value:SetAlpha(0);f[kind]=value
            end
        end
        return f
    end
    local function makeCountdown(key)
        local cd=CreateFrame("Cooldown",nil,cells[key],"CooldownFrameTemplate")
        cd:SetAllPoints();cd:SetDrawSwipe(false);cd:SetDrawEdge(false);cd:SetDrawBling(false);cd:SetHideCountdownNumbers(false)
        if cd.SetCountdownFont then pcall(cd.SetCountdownFont,cd,"GameFontHighlightLarge") end
        pcall(function()
            local fmt=C_StringUtil.CreateNumericRuleFormatter()
            fmt:SetBreakpoints({{threshold=0,format="%d",step=1,rounding=Enum.NumericRuleFormatRounding.Up}})
            cd:SetCountdownFormatter(fmt);cd:SetMinimumCountdownDuration(0)
        end)
        cd:SetAlpha(0);cooldowns[key]=cd
    end
    local function clearCD(key)
        local cd=cooldowns[key]
        cd:SetAlpha(0)
        if cd.hasFeed then pcall(cd.Clear,cd);cd.hasFeed=false end
        cells[key].text:SetAlpha(1);show(key,nil)
    end
    local function updateUsable(useKey,id)
        local usable,noPower=C_Spell.IsSpellUsable(id)
        noPower=boolean(noPower)
        -- A friendly smart cast must not be rejected by an enemy range test.
        local range
        if id==395160 or id==361469 or id==431443 or id==362969 or id==356995 or id==1265872 or id==1292321 then
            range=boolean(C_Spell.IsSpellInRange(id,"target"))
        end
        if noPower==true or range==false then show(useKey,0)
        elseif type(usable)=="boolean" or type(usable)=="secret" then
            local use=cells[useKey]
            use.yes:SetAlphaFromBoolean(usable,1,0);use.no:SetAlphaFromBoolean(usable,0,1)
            use.text:SetAlpha(0)
        end
    end

    -- Use only an explicitly recognised active button. Both breaths share a base.
    -- Some spellbooks replace Deep Breath at learn time, before action overrides.
    local function resolve(row)
        local base=row[3]
        local id=override(base)
        if not id then return end
        if layout.spec==1473 and base==357210 and (id==357210 or id==433874) then
            local eons=boolean(C_SpellBook.IsSpellKnown(403631))
            if eons==nil then return end
            if eons then
                id=override(403631)
                if not id then return end
            end
        end
        local matches=false
        for i=4,#row do if id==row[i] then matches=true end end
        if not matches then return false end
        local learned=boolean(C_SpellBook.IsSpellKnown(id))
        if learned~=true and id~=row[4] then learned=boolean(C_SpellBook.IsSpellKnown(row[4])) end
        if learned~=true and base~=row[4] then learned=boolean(C_SpellBook.IsSpellKnown(base)) end
        if learned==true then return id end
        return learned
    end
    local function displayNumber(key,value)
        if type(value)=="number" or type(value)=="secret" then cells[key].text:SetText(value) end
    end
    local function readCharges(key,id)
        local info=C_Spell.GetSpellCharges(id)
        if info and number(info.maxCharges)~=0 then
            displayNumber(key,info.currentCharges)
            return number(info.currentCharges)
        end
    end
    local function updateSpell(row)
        local key=row[1]
        local useKey,cdKey=key..".available",key..".cooldown"
        show(useKey,nil)
        local id=resolve(row)
        if not id then
            if id==false then show(useKey,0) end
            clearCD(cdKey)
            return
        end
        if not pcall(updateUsable,useKey,id) then show(useKey,nil) end
        -- A recharge may already be in progress with a usable charge left.
        -- Only branch on a public count. Restricted values go to the UI unchanged.
        local count
        local chargeKey=key=="prescience" and "charges" or key..".charges"
        if cells[chargeKey] then
            local ok,n=pcall(readCharges,chargeKey,id)
            if ok then count=n end
        end
        if count and count>0 then clearCD(cdKey);show(cdKey,"OK");return end
        if count==0 then show(useKey,0);show(cdKey,nil) end
        local info=C_Spell.GetSpellCooldown(id)
        if not info or boolean(info.isEnabled)~=true then clearCD(cdKey);return end
        local duration
        if count==0 then
            local ok,clock=pcall(C_Spell.GetSpellChargeDuration,id)
            if ok then duration=clock end
        else duration=C_Spell.GetSpellCooldownDuration(id,true) end
        if duration then
            local cd=cooldowns[cdKey]
            cd.hasFeed=true;cd:SetCooldownFromDurationObject(duration)
            local running=duration:IsActive()
            cd:SetAlphaFromBoolean(running,1,0)
            if count~=0 then show(cdKey,"OK") end
            cells[cdKey].text:SetAlphaFromBoolean(running,0,1)
        else
            clearCD(cdKey)
            if count~=0 and addon.Templates.PublicZeroCooldown(info) then show(cdKey,"OK") end
        end
    end
    local function setupAuras()
        if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
            C_AddOns.LoadAddOn("Blizzard_AuraContainer")
            if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then return end
        end
        local containers={}
        for index,rule in ipairs(layout.auras) do
            local key,unit,id,mode=unpack(rule)
            local container=containers[unit]
            if not container then
                container=CreateFrame("AuraContainer",nil,panel,"CustomAuraContainerTemplate")
                container:SetEnabled(false);container:SetSize(1,1);container:SetPoint("TOPLEFT",panel);container:SetUnit(unit)
                containers[unit]=container
            end
            local host=cells[key]
            local function initialize(button)
                local ok=pcall(function()
                    pcall(button.SetMouseClickEnabled,button,false);pcall(button.SetMouseMotionEnabled,button,false)
                    button:ClearAllPoints();button:SetSize(host:GetWidth(),host:GetHeight());button:SetAllPoints(host);button:SetFrameLevel(host:GetFrameLevel()+1)
                    local bg=button:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.02,.02,.02,1)
                    local v=button:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge");v:SetAllPoints()
                    if not mode then v:SetText("1")
                    else
                        local fmt=C_StringUtil.CreateNumericRuleFormatter()
                        fmt:SetBreakpoints({{threshold=0,format="%d",step=1,rounding=Enum.NumericRuleFormatRounding.Up}})
                        if mode=="seconds" then button:SetDurationText(v,{textFormatter=fmt})
                        else button:SetApplicationCount(v,{formatter=fmt}) end
                    end
                end)
                if ok then show(key,0) end
            end
            local filter=unit=="target" and "HARMFUL|PLAYER" or "HELPFUL|PLAYER"
            pcall(function()
                container:AddAuraSlot(layout.name..index,filter,{candidateFilters={includeSpellIDs={[id]=true},excludeSpellIDs={}},initializeFrame=initialize})
            end)
        end
        for _,container in pairs(containers) do container:SetEnabled(true);container:UpdateAllAuras() end
        auras=containers
    end
    -- Same context encoding as the Havoc panel.
    local function updateInputContext()
        local context
        if GetCurrentKeyBoardFocus() or (GameMenuFrame and GameMenuFrame:IsShown()) then context=3
        elseif SpellIsTargeting() then context=4
        elseif UnitIsDeadOrGhost("player") or not UnitAffectingCombat("player") then context=0
        else context=1 end
        show("player.input_context",context)
    end

    -- Only consume public fields when classifying a cast.
    -- The non-secret isTradeskill field exists (true or false) on every cast.
    -- Empty payload = idle. Incomplete or restricted payload = unknown.
    local function idle(...)
        local count=select("#",...)
        return count==0 or (count==1 and type((...))=="nil")
    end
    -- Augmentation uses two spare cells. Only publish explicitly public cast data.
    local castKinds={[361469]=1,[431443]=1,[395152]=2,[395160]=3}
    local function reportCast(...)
        if idle(...) then
            show("player.casting",0)
            if cells["player.cast_kind"] then
                show("player.cast_kind",0);show("player.cast_left",0)
            end
            return
        end
        if boolean(select(6,...))==nil then return end
        show("player.casting",1)
        if not cells["player.cast_kind"] then return end
        local id=number(select(9,...))
        local finish=number(select(5,...))
        if id and id>0 then show("player.cast_kind",castKinds[id] or 9) end
        if finish and finish>0 then
            show("player.cast_left",math.ceil(math.max(0,finish-GetTime()*1000)))
        end
    end
    local function updateCast()
        reportCast(UnitCastingInfo("player"))
    end
    local function reportChannel(...)
        if idle(...) then
            show("player.channeling",0);show("player.empowering",0)
            if cells["player.disintegrating"] then show("player.disintegrating",0) end
            return
        end
        -- UnitChannelInfo returns isEmpowered at index 9, numEmpowerStages at 10.
        local empowered=boolean(select(9,...))
        if empowered~=nil then
            show("player.channeling",empowered and 0 or 1)
            show("player.empowering",empowered and 1 or 0)
            if cells["player.disintegrating"] and not empowered then
                -- Only public ID and end time can identify a Disintegrate tail.
                local id=number(select(8,...))
                local finish=number(select(5,...))
                if id and id>0 then show("player.disintegrating",id==356995 and 1 or 0) end
                if finish and finish>0 then
                    show("player.channel_remains",math.ceil(math.max(0,finish-GetTime()*1000)))
                end
            end
        end
    end
    local function updateChannel()
        reportChannel(UnitChannelInfo("player"))
    end
    local function updateMoving()
        local speed=number(GetUnitSpeed("player"))
        if speed and speed>=0 then show("player.moving",speed>0 and 1 or 0) end
    end
    local function updatePower()
        displayNumber("essence",UnitPower("player",Enum.PowerType.Essence))
    end
    local function updateCastTime(key,id)
        local info=C_Spell.GetSpellInfo(id)
        if info then
            local ms=number(info.castTime)
            if ms and ms>=0 then show(key,math.floor(ms+.5))
            elseif ms==nil then displayNumber(key,info.castTime) end
        end
    end
    local function updateTarget()
        local exists=boolean(UnitExists("target"));local valid=boolean(UnitCanAttack("player","target"))
        local dead=boolean(UnitIsDeadOrGhost("target"))
        if exists==false or valid==false or dead==true then show("target.attackable",0)
        elseif exists==true and valid==true and dead==false then show("target.attackable",1)
        else show("target.attackable",nil) end
    end
    local function updateGCD()
        local gcd=C_Spell.GetSpellCooldown(61304)
        if gcd and boolean(gcd.isEnabled)~=false then
            local start,dur=number(gcd.startTime),number(gcd.duration)
            if start and start>=0 and dur and dur>=0 then
                show("gcd.remains",math.ceil(math.max(0,start+dur-GetTime())*1000))
                if dur>0 then show("gcd.max",math.floor(dur*1000+.5)) end
            end
        end
    end

    local function refresh()
        -- The aura-owned rows are maintained by the engine. Other samples expire here.
        for _,key in ipairs({"target.attackable","player.input_context","player.casting","player.channeling",
            "player.empowering","essence","gcd.max","gcd.remains","charges","eruption.cast_ms","ebon_might.cast_ms",
            "player.channel_remains","player.moving","player.disintegrating","fire_breath.charges",
            "player.cast_kind","player.cast_left"}) do
            if cells[key] then show(key,nil) end
        end
        for _,row in ipairs(spellRows) do
            if not pcall(updateSpell,row) then
                show(row[1]..".available",nil);clearCD(row[1]..".cooldown")
            end
        end
        pcall(updateInputContext);pcall(updateCast);pcall(updateChannel)
        pcall(updatePower);pcall(updateTarget);pcall(updateGCD)
        if layout.spec==1473 then
            pcall(updateCastTime,"eruption.cast_ms",395160)
            pcall(updateCastTime,"ebon_might.cast_ms",395152)
        else pcall(updateMoving) end
    end
    local function build()
        panel=CreateFrame("Frame","RyoGeese"..layout.name.."Panel",UIParent,"BackdropTemplate")
        panel:Hide()
        local physical=GetPhysicalScreenSize()
        if physical and physical>0 then panel:SetScale(1.35*UIParent:GetWidth()/physical) end
        panel:SetSize(578,306)
        -- Keep the entire source matrix clear of default action-bar tooltips.
        local position=type(MindBlastBox01DB)=="table" and MindBlastBox01DB[positionKey]
        if type(position)=="table" and type(position.x)=="number" and type(position.y)=="number"
            and position.x>=0 and position.x<=1 and position.y>=0 and position.y<=1 then
            local scale=UIParent:GetEffectiveScale()/panel:GetEffectiveScale()
            panel:SetPoint("CENTER",UIParent,"BOTTOMLEFT",position.x*UIParent:GetWidth()*scale,position.y*UIParent:GetHeight()*scale)
        else
            panel:SetPoint("LEFT",UIParent,"LEFT",24,0)
        end
        panel:SetClampedToScreen(true);panel:SetMovable(true);panel:EnableMouse(true);panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart",function(self) if not InCombatLockdown() then self:StartMoving() end end)
        panel:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing()
            local x,y=self:GetCenter()
            if x and y and type(MindBlastBox01DB)=="table" then
                local scale=self:GetEffectiveScale()/UIParent:GetEffectiveScale()
                MindBlastBox01DB[positionKey]={x=x*scale/UIParent:GetWidth(),y=y*scale/UIParent:GetHeight()}
            end
        end)
        local bg=panel:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(0,0,0,1)
        outline(panel)
        addon.CreateDashLocator(panel,nil,"SQUARE"):SetPoint("TOPLEFT",4,-2)
        addon.CreateDashLocator(panel,nil,"L"):SetPoint("CENTER",panel,"TOPLEFT",408,-40)
        addon.CreateDashLocator(panel,nil,"BARS"):SetPoint("BOTTOMRIGHT",-4,2)
        if addon.Trinket then addon.Trinket.Attach(panel) end
        label(panel,"Dash01  "..layout.label.." · 单体",23,0,140)
        label(panel,"可用 / 冷却",48,29,96);label(panel,"可用 / 冷却",202,29,96)
        label(panel,"资源 / 状态",318,29,80);label(panel,"增益 / 施法",449,29,94)
        cells={};cooldowns={}
        for k,r in pairs(layout.cells) do makeCell(k,r) end
        label(panel,"零值",267,0,34);show("zero_reference","0");show("spec",layout.spec);show("version",1217)
        for i,row in ipairs(spellRows) do
            local x=4+math.floor((i-1)/8)*154;local y=56+((i-1)%8)*29
            local slot=CreateFrame("Frame",nil,panel,"BackdropTemplate")
            slot:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y);slot:SetSize(75,24)
            outline(slot)
            local icon=slot:CreateTexture(nil,"ARTWORK")
            icon:SetSize(19,19);icon:SetPoint("LEFT",slot,"LEFT",2,0)
            icon:SetTexture(C_Spell.GetSpellTexture(row[4]))
            local name=label(slot,row[2],23,1,51)
            local face,_,flags=name:GetFont()
            if face then name:SetFont(face,9,flags) end
            makeCountdown(row[1]..".cooldown")
        end
        label(panel,"输入",334,0,26)
        for i,row in ipairs(layout.stats) do
            local rect=layout.cells[row[1]]
            label(panel,row[2],rect[1]-76,rect[2],76)
        end
        local elapsed=0
        panel:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=.15 then elapsed=0;refresh() end
        end)
    end
    return function(active,event)
        if not active then
            if panel and panel:IsShown() then panel:Hide() end
            return
        end
        if not panel and InCombatLockdown() then return end
        local first=not panel
        if first then build() end
        if not auras and not InCombatLockdown() and (first or event=="PLAYER_REGEN_ENABLED") then pcall(setupAuras) end
        if auras and (event=="PLAYER_TARGET_CHANGED" or not panel:IsShown()) then
            for unit,container in pairs(auras) do
                if unit=="target" or event~="PLAYER_TARGET_CHANGED" then pcall(container.UpdateAllAuras,container) end
            end
        end
        refresh();panel:Show()
    end
end

local panels={
    [1473]=register(addon.AugmentationLayout),
    [1467]=register(addon.FlameshaperLayout),
}
local events=CreateFrame("Frame")
for _,evt in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED"}) do
    events:RegisterEvent(evt)
end
events:SetScript("OnEvent",function(_,event)
    local spec,class=addon.Templates.CurrentSpec()
    local selected=class=="EVOKER" and panels[spec]
    for _,toggle in pairs(panels) do if toggle~=selected then toggle(false,event) end end
    if selected then selected(true,event) end
end)
