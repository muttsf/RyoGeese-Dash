-- SPDX-License-Identifier: GPL-3.0-only
-- Visible Vengeance facts. All skill priorities are evaluated by the desktop tool.
local _, addon = ...
local layout, public = addon.VengeanceLayout, addon.Templates.Public
local panel, cells, cooldowns, auras
local events = CreateFrame("Frame")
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
    if key:match("%.available$") or key=="player.channeling" or key=="metamorphosis.cooling" then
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
    local range
    -- Ground-targeted sigils and self buffs have no enemy spell range.
    if id~=187827 and id~=204596 and id~=390163 and id~=258920 and id~=247454 then
        range=boolean(C_Spell.IsSpellInRange(id,"target"))
    end
    if noPower==true or range==false then show(useKey,0)
    elseif type(usable)=="boolean" or type(usable)=="secret" then
        local use=cells[useKey]
        use.yes:SetAlphaFromBoolean(usable,1,0);use.no:SetAlphaFromBoolean(usable,0,1)
        use.text:SetAlpha(0)
    end
end
-- Only the UI handles restricted values. Recharge and immediate availability
-- are separate observations: one charge can be ready while the other refills.
local function displayNumber(key,value)
    if type(value)=="number" or type(value)=="secret" then cells[key].text:SetText(value) end
end
local function readCharges(key,id)
    local info=C_Spell.GetSpellCharges(id)
    if not info or number(info.maxCharges)==0 then return end
    displayNumber(key..".charges",info.currentCharges)
    return number(info.currentCharges)
end
local function updateRecharge(key,id)
    local clock=C_Spell.GetSpellChargeDuration(id)
    if not clock then return end
    local cd=cooldowns[key]
    cd.hasFeed=true;cd:SetCooldownFromDurationObject(clock)
    local active=clock:IsActive()
    cd:SetAlphaFromBoolean(active,1,0)
    -- An idle clock by itself is not a charge count.
    cells[key].text:SetAlphaFromBoolean(active,0,1)
end

local function glaiveID()
    local id=override(204157)
    if id==1283344 or id==442294 then return id end
    local original=override(185123)
    if original==1283344 or original==442294 then return original end
    if id==204157 then return id end
end
local function resolve(row)
    local base=row[3]
    local id
    if base==204157 then id=glaiveID() else id=override(base) end
    if not id then return end
    local match=false
    for i=4,#row do if row[i]==id then match=true end end
    if not match then return false end
    local learned=boolean(C_SpellBook.IsSpellKnown(base))
    if id~=base and learned~=true then learned=boolean(C_SpellBook.IsSpellKnown(id)) end
    if base==204157 and learned~=true then learned=boolean(C_SpellBook.IsSpellKnown(185123)) end
    if learned==true then return id end
    return learned
end
local function updateSpell(row)
    local key=row[1]
    local useKey,cdKey=key..".available",key..".cooldown"
    show(useKey,nil)
    local id=resolve(row)
    if not id then
        if id==false then show(useKey,0) end
        clearCD(cdKey);return
    end
    if not pcall(updateUsable,useKey,id) then show(useKey,nil) end
    local count
    if cells[key..".charges"] then
        local ok,n=pcall(readCharges,key,id)
        if ok then count=n end
        pcall(updateRecharge,key..".recharge",id)
    end
    if count and count>0 then clearCD(cdKey);show(cdKey,"OK");return end
    if count==0 then show(useKey,0);clearCD(cdKey);return end
    local info=C_Spell.GetSpellCooldown(id)
    if not info or boolean(info.isEnabled)~=true then clearCD(cdKey);return end
    local duration=C_Spell.GetSpellCooldownDuration(id,true)
    if duration then
        local cd=cooldowns[cdKey]
        cd.hasFeed=true;cd:SetCooldownFromDurationObject(duration)
        local running=duration:IsActive()
        if key=="metamorphosis" then
            local flag=cells["metamorphosis.cooling"]
            flag.yes:SetAlphaFromBoolean(running,1,0)
            flag.no:SetAlphaFromBoolean(running,0,1)
            flag.text:SetAlpha(0)
        end
        cd:SetAlphaFromBoolean(running,1,0)
        show(cdKey,"OK");cells[cdKey].text:SetAlphaFromBoolean(running,0,1)
    else
        clearCD(cdKey)
        if addon.Templates.PublicZeroCooldown(info) then
            show(cdKey,"OK")
            if key=="metamorphosis" then show("metamorphosis.cooling",0) end
        end
    end
end
-- Keep target damage and personal mitigation distinct. See 12.1.7.71319
-- spells 207771, 1256301/2 (Voidfall), and 1270476 (free Metamorphosis).
local AURAS={
    {"soul_fragments.aura","player",203981,"stack"},
    {"buff.metamorphosis.remains","player",187827,"seconds"},
    {"buff.untethered_rage.remains","player",1270476,"seconds"},
    {"dot.fiery_brand.remains","target",207771,"seconds"},
    {"buff.fiery_brand.remains","player",207771,"seconds"},
    {"buff.voidfall_building.stack","player",1256301,"stack"},
    {"buff.voidfall_spending.stack","player",1256302,"stack"},
    {"buff.rending_strike.up","player",442442},
    {"buff.glaive_flurry.up","player",442435},
    {"buff.seething_anger.stack","player",1270547,"stack"},
}
local function setupAuras()
    if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
        C_AddOns.LoadAddOn("Blizzard_AuraContainer")
        if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then return end
    end
    local containers={}
    for index,rule in ipairs(AURAS) do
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
        local filter=unit=="player" and "HELPFUL" or "HARMFUL|PLAYER"
        pcall(function()
            container:AddAuraSlot("vengeance"..index,filter,{candidateFilters={includeSpellIDs={[id]=true},excludeSpellIDs={}},initializeFrame=initialize})
        end)
    end
    for _,container in pairs(containers) do container:SetEnabled(true);container:UpdateAllAuras() end
    auras=containers
end
-- Only a confirmed living player can report out of combat (0) or in combat (1).
local function updateInputContext()
    local context
    if GetCurrentKeyBoardFocus() or (GameMenuFrame and GameMenuFrame:IsShown()) then context=3
    elseif SpellIsTargeting() then context=4
    else
        local dead=boolean(UnitIsDeadOrGhost("player"))
        if dead==true then context=2
        elseif dead==false then
            local combat=boolean(UnitAffectingCombat("player"))
            if combat~=nil then context=combat and 1 or 0 end
        end
    end
    show("player.input_context",context)
end
local function updateChannel()
    local duration=UnitChannelDuration("player")
    if not duration then show("player.channeling",0);return end
    local cell=cells["player.channeling"]
    local active=duration:IsActive()
    cell.yes:SetAlphaFromBoolean(active,1,0)
    cell.no:SetAlphaFromBoolean(active,0,1)
    cell.text:SetAlpha(0)
end
local function updatePower()
    displayNumber("fury",UnitPower("player",Enum.PowerType.Fury))
end
local function updateFragments()
    -- Soul Cleave's current count, never a history of player casts.
    displayNumber("soul_fragments",C_Spell.GetSpellCastCount(228477))
end
local function updateGlaive()
    local id=glaiveID()
    if id then show("buff.reavers_glaive.up",id==204157 and 0 or 1) end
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
    -- The AuraContainer owns its own slots. Never keep an old polled value.
    for _,key in ipairs({"target.attackable","player.input_context","player.channeling",
        "metamorphosis.cooling","fury","soul_fragments","gcd.max","gcd.remains",
        "buff.reavers_glaive.up"}) do show(key,nil) end
    for _,row in ipairs(spellRows) do
        local key=row[1]
        if cells[key..".charges"] then
            show(key..".charges",nil)
            clearCD(key..".recharge")
        end
        if not pcall(updateSpell,row) then
            show(key..".available",nil);clearCD(key..".cooldown")
            if key=="metamorphosis" then show("metamorphosis.cooling",nil) end
        end
    end
    pcall(updateInputContext);pcall(updateChannel);pcall(updatePower);pcall(updateFragments)
    pcall(updateGlaive);pcall(updateTarget);pcall(updateGCD)
end
local function build()
    panel=CreateFrame("Frame","RyoGeeseVengeancePanel",UIParent,"BackdropTemplate")
    panel:Hide()
    local physical=GetPhysicalScreenSize()
    if physical and physical>0 then panel:SetScale(1.35*UIParent:GetWidth()/physical) end
    panel:SetSize(578,306)
    -- Keep the entire source matrix clear of default action-bar tooltips.
    local position=type(MindBlastBox01DB)=="table" and MindBlastBox01DB.vengeancePanelCenter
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
            MindBlastBox01DB.vengeancePanelCenter={x=x*scale/UIParent:GetWidth(),y=y*scale/UIParent:GetHeight()}
        end
    end)
    local bg=panel:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(0,0,0,1)
    outline(panel)
    addon.CreateDashLocator(panel,nil,"SQUARE"):SetPoint("TOPLEFT",4,-2)
    addon.CreateDashLocator(panel,nil,"L"):SetPoint("CENTER",panel,"TOPLEFT",408,-40)
    addon.CreateDashLocator(panel,nil,"BARS"):SetPoint("BOTTOMRIGHT",-4,2)
    if addon.Trinket then addon.Trinket.Attach(panel) end
    label(panel,"Dash01  复仇 · 单体",23,0,140)
    label(panel,"可用 / 冷却",48,29,96);label(panel,"可用 / 冷却",202,29,96)
    label(panel,"资源 / 状态",318,29,80);label(panel,"增益 / 目标",449,29,94)
    cells={};cooldowns={}
    for k,r in pairs(layout.cells) do makeCell(k,r) end
    label(panel,"零值",267,0,34);show("zero_reference","0");show("spec",581);show("version",1217)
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
    for i,key in ipairs({"fracture","fiery_brand","immolation_aura"}) do
        local rect=layout.cells[key..".charges"]
        label(panel,({"破裂 层/秒","烙印 层/秒","光环 层/秒"})[i],158,rect[2],75)
        makeCountdown(key..".recharge")
    end
    label(panel,"输入",334,0,26)
    label(panel,"引导 / 变身CD",158,259,75)
    for i,row in ipairs(layout.stats) do
        label(panel,row[2],316+math.floor((i-1)/8)*131,56+((i-1)%8)*29,76)
    end
    local elapsed=0
    panel:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.15 then elapsed=0;refresh() end
    end)
end
local function selectPanel(event)
    local spec,class=addon.Templates.CurrentSpec()
    if spec~=581 or class~="DEMONHUNTER" then
        if panel then panel:Hide() end
        return
    end
    local first=not panel
    if first then build() end
    if not auras and (first or event=="PLAYER_REGEN_ENABLED") then pcall(setupAuras) end
    refresh();panel:Show()
end
for _,evt in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED"}) do events:RegisterEvent(evt) end
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_TARGET_CHANGED" then
        if panel and panel:IsShown() then refresh();if auras and auras.target then pcall(auras.target.UpdateAllAuras,auras.target) end end
    else selectPanel(event) end
end)
