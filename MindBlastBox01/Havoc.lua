-- SPDX-License-Identifier: GPL-3.0-only
-- Visible Havoc facts. All skill priorities are evaluated by the desktop tool.
local _, addon = ...
local layout, public = addon.HavocLayout, addon.Templates.Public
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
    cd.integerSeconds=pcall(function()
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
    local range=boolean(C_Spell.IsSpellInRange(id,"target"))
    if noPower==true or range==false then show(useKey,0)
    elseif type(usable)=="boolean" then
        local use=cells[useKey]
        use.yes:SetAlphaFromBoolean(usable,1,0);use.no:SetAlphaFromBoolean(usable,0,1)
        use.text:SetAlpha(0)
    end
end
local function updateSpell(row)
    local key,base,id=row[1],row[3],row[4]
    local useKey,cdKey=key..".available",key..".cooldown"
    show(useKey,nil)
    if key=="metamorphosis" then show("metamorphosis.cooling",nil) end
    local active=override(base)
    if not active then clearCD(cdKey);return end
    if active~=id then show(useKey,0);clearCD(cdKey);return end
    local learned=boolean(C_SpellBook.IsSpellKnown(base))
    if id~=base and learned~=true then
        local transformed=boolean(C_SpellBook.IsSpellKnown(id))
        if transformed==true or transformed==nil then learned=transformed end
    end
    if learned==nil then clearCD(cdKey);return end
    if not learned then show(useKey,0);clearCD(cdKey);return end
    -- A failed target/range query does not invalidate the spell's own timer.
    if not pcall(updateUsable,useKey,id) then show(useKey,nil) end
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
local AURAS={
    {"buff.initiative.up","player",391215},{"buff.eternal_hunt.up","player",1271092},
    {"buff.rending_strike.up","player",442442},{"buff.glaive_flurry.up","player",442435},
    {"debuff.reavers_mark.stack","target",442624,"stack"},{"debuff.essence_break.up","target",320338},
    {"buff.inertia_trigger.up","player",1215159},{"buff.demonsurge.remains","player",452416,"seconds"},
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
            container:AddAuraSlot("havoc"..index,filter,{candidateFilters={includeSpellIDs={[id]=true},excludeSpellIDs={}},initializeFrame=initialize})
        end)
    end
    for _,container in pairs(containers) do container:SetEnabled(true);container:UpdateAllAuras() end
    auras=containers
end
-- 1 permits a bound skill. Other values explain a pause in the desktop window.
local function updateInputContext()
    local context
    if GetCurrentKeyBoardFocus() or (GameMenuFrame and GameMenuFrame:IsShown()) then context=3
    elseif SpellIsTargeting() then context=4
    elseif UnitIsDeadOrGhost("player") or not UnitAffectingCombat("player") then context=0
    else context=1 end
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
    show("fury",nil)
    local value=UnitPower("player",Enum.PowerType.Fury)
    if type(value)=="number" then cells.fury.text:SetText(value) end
end
local function updateForm()
    local a,b=override(188499),override(162794)
    if a==188499 and b==162794 then show("buff.metamorphosis.up",0)
    elseif a==210152 and b==201427 then show("buff.metamorphosis.up",1)
    else show("buff.metamorphosis.up",nil) end
end
local function updateGlaive()
    local glaive=override(185123)
    show("buff.reavers_glaive.up",glaive==442294 and 1 or (glaive==185123 and 0 or nil))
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
local function updateCharges()
    local charge=C_Spell.GetSpellCharges(258920)
    if not charge then clearCD("full_recharge_time");return end
    local count=charge.currentCharges
    if type(count)=="number" or type(count)=="secret" then cells.charges.text:SetText(count) end
    local n,m=number(count),number(charge.maxCharges)
    local start,duration,rate=number(charge.cooldownStartTime),number(charge.cooldownDuration),number(charge.chargeModRate)
    local key="full_recharge_time"
    if n and m and m>0 and n==m then
        clearCD(key);show(key,0)
    elseif n and n>=0 and m and m>n and start and start>0 and duration and duration>0 and rate==1 then
        clearCD(key);show(key,math.ceil(math.max(0,start+duration-GetTime())+(m-n-1)*duration))
    elseif (n and n>=0 and m and m-n==1) or (not n and m==1 and boolean(charge.isActive)==true) then
        -- The native clock times the NEXT charge. It is a full recharge only
        -- when exactly one is missing. Never inspect its restricted seconds.
        local cd=cooldowns[key]
        local clock=cd.integerSeconds and C_Spell.GetSpellChargeDuration(258920)
        if not clock then clearCD(key);return end
        cd.hasFeed=true;cd:SetCooldownFromDurationObject(clock)
        local active=clock:IsActive()
        cd:SetAlphaFromBoolean(active,1,0)
        show(key,nil);cells[key].text:SetAlphaFromBoolean(active,0,1)
    else
        clearCD(key)
    end
end
local function refresh()
    for _,row in ipairs(spellRows) do
        local ok=pcall(updateSpell,row)
        if not ok then
            show(row[1]..".available",nil);clearCD(row[1]..".cooldown")
            if row[1]=="metamorphosis" then show("metamorphosis.cooling",nil) end
        end
    end
    if not pcall(updateInputContext) then show("player.input_context",nil) end
    if not pcall(updateChannel) then show("player.channeling",nil) end
    pcall(updatePower)
    -- Keep failure local to its own cells; never reuse last poll's value.
    for _,key in ipairs({"target.attackable","buff.metamorphosis.up","buff.reavers_glaive.up","gcd.max","gcd.remains","charges"}) do show(key,nil) end
    pcall(updateForm);pcall(updateGlaive);pcall(updateTarget);pcall(updateGCD)
    if not pcall(updateCharges) then clearCD("full_recharge_time") end
end
local function build()
    panel=CreateFrame("Frame","RyoGeeseHavocPanel",UIParent,"BackdropTemplate")
    panel:Hide()
    local physical=GetPhysicalScreenSize()
    if physical and physical>0 then panel:SetScale(1.35*UIParent:GetWidth()/physical) end
    panel:SetSize(578,306)
    -- Keep the entire source matrix clear of default action-bar tooltips.
    local position=type(MindBlastBox01DB)=="table" and MindBlastBox01DB.havocPanelCenter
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
            MindBlastBox01DB.havocPanelCenter={x=x*scale/UIParent:GetWidth(),y=y*scale/UIParent:GetHeight()}
        end
    end)
    local bg=panel:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(0,0,0,1)
    outline(panel)
    addon.CreateDashLocator(panel,nil,"SQUARE"):SetPoint("TOPLEFT",4,-2)
    addon.CreateDashLocator(panel,nil,"L"):SetPoint("CENTER",panel,"TOPLEFT",408,-40)
    addon.CreateDashLocator(panel,nil,"BARS"):SetPoint("BOTTOMRIGHT",-4,2)
    if addon.Trinket then addon.Trinket.Attach(panel) end
    label(panel,"Dash01  浩劫 · 单体",23,0,140)
    label(panel,"可用 / 冷却",48,29,96);label(panel,"可用 / 冷却",202,29,96)
    label(panel,"资源 / 状态",318,29,80);label(panel,"增益 / 目标",449,29,94)
    cells={};cooldowns={}
    for k,r in pairs(layout.cells) do makeCell(k,r) end
    label(panel,"零值",267,0,34);show("zero_reference","0");show("spec",577);show("version",1217)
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
    makeCountdown("full_recharge_time")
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
    if spec~=577 or class~="DEMONHUNTER" then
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

