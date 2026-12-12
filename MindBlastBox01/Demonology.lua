-- SPDX-License-Identifier: GPL-3.0-only
-- Demonology facts inside the original Dash shell. No rotation, pet estimate or combat-value persistence.
local _, addon = ...
local Templates = addon.Templates
local Demo = {}
addon.Demonology = Demo

local A = {
    {key="dogs",label="恐惧猎犬",spellID=104316},
    {key="tyrant",label="恶魔暴君",spellID=265187},
    {key="imp_lord",label="小鬼领主",spellID=1276452},
    {key="fel_ravager",label="邪能蹂躏者",spellID=1276467},
    {key="doomguard",label="末日守卫",spellID=1276672},
    {key="siphon",label="能量虹吸",spellID=264130},
    {key="implosion",label="内爆",spellID=196277},
}

local D = {
    {key="core",label="恶魔之核",spellID=264173},
    {key="argus",label="Argus",spellID=1276166},
    {key="imps",label="野生小鬼",spellID=nil},
    -- Ordinary supply buffs: native duration text, never zero-stack absence inference.
    {key="infernal_bolt",label="狱火箭",spellID=433891,displayMode="duration"},
    {key="ruination",label="陨灭",spellID=433885,displayMode="duration"},
}

local function message(text) print("|cff66ccff[DASH 恶魔术]|r " .. text) end
-- Persist only a public spell identity requested by scan/bind, never an aura count or timer.
local function impSettings(create)
    local db=type(MindBlastBox01DB)=="table" and MindBlastBox01DB.dash
    if type(db)~="table" then return end
    if db.demonology==nil and create then db.demonology={} end
    if type(db.demonology)=="table" then return db.demonology end
end

local function savedImpIdentity()
    local settings=impSettings(false)
    local record=settings and Templates.Public(settings.wildImpsIdentity,"table")
    if not record then return end
    local id=Templates.Public(record.spellID,"number")
    if Templates.Public(record.schema,"number")~=1 or Templates.Public(record.specID,"number")~=266 or
        Templates.Public(record.interface,"number")~=120105 or
        Templates.Public(record.source,"string")~="PUBLIC_NAME_SCAN_NATIVE_BIND" then return end
    if id and id>0 and id<2147483648 and id%1==0 then return id end
end

local View = {}
View.__index = View

function View:Row(column, order, key, label, wide)
    local row = CreateFrame("Frame", nil, self.window, "BackdropTemplate")
    row:SetSize(134, order == 1 and 40 or 34)
    row:SetPoint("TOPLEFT", self.window, "TOPLEFT", ({8,150,292,436})[column], -self.rowTop(order))
    row:SetBackdrop(self.backdrop); row:SetBackdropColor(0.02,0.02,0.02,1)
    local name = row:CreateFontString(nil,"ARTWORK","GameFontNormalSmall")
    name:SetPoint("LEFT",4,0); name:SetWidth(wide and 42 or 80)
    local path, _, flags = name:GetFont()
    if path then name:SetFont(path,9,flags) end
    name:SetWordWrap(false); name:SetText(label)
    local cell = CreateFrame("Frame",nil,row,"BackdropTemplate")
    cell:SetSize(wide and 82 or 42, order == 1 and 36 or 30)
    cell:SetPoint("RIGHT",-2,0); cell:SetBackdrop(self.backdrop); cell:SetBackdropColor(0.02,0.02,0.02,1)
    local value = cell:CreateFontString(nil,"OVERLAY",self.font)
    value:SetAllPoints(cell); value:SetText("?")
    if wide then
        local face, _, style = value:GetFont()
        if face then value:SetFont(face,16,style) end
    end
    local result={row=row,cell=cell,name=name,value=value}
    self.rows[key]=result
    return result
end

function View:Known(spellID)
    -- SPELLS_CHANGED may fire in combat; confirm current public learning state
    -- instead of reusing or leaving an invalidated cache empty until combat ends.
    local ok, value = pcall(function()
        return Templates.Public(C_SpellBook.IsSpellKnown(spellID),"boolean")
    end)
    self.known[spellID] = ok and value or nil
    -- Preserve an explicit false (unlearned), instead of treating it as a query failure.
    if ok and value == false then self.known[spellID] = false end
    return self.known[spellID]
end

function View:Availability(spellID)
    local known=self:Known(spellID)
    -- An override is an identity observation, independent of learned/ready.
    local ok,effective=pcall(function()
        return Templates.Public(C_Spell.GetOverrideSpell(spellID,0,true,0),"number")
    end)
    if not ok or effective==nil then return nil,"OVERRIDE_UNCONFIRMED" end
    if effective~=spellID then
        if spellID==1276452 and effective==132411 then
            return nil,"CONFIRMED_BASE_REPLACED",effective
        end
        return nil,"BASE_REPLACED",effective
    end
    if known==nil then return nil,"KNOWN_UNCONFIRMED" end
    return known,known and "KNOWN_TRUE" or "KNOWN_FALSE_BASE_ID",effective
end

function View:RefreshMetadata(slot,row,currentID)
    local ok=pcall(function()
        if slot.spellID==1276452 then
            -- GetSpellInfo(base) may follow the temporary replacement's metadata.
            local _,original=C_Spell.GetSpellTexture(slot.spellID)
            local icon=Templates.Public(original,"number")
            if not icon or icon<=0 then error("ORIGINAL_ICON_UNCONFIRMED") end
            row.name:SetText(slot.label); row.icon:SetTexture(icon)
            return
        end
        local info=C_Spell.GetSpellInfo(currentID or slot.spellID)
        if type(info)~="table" then error("SPELL_METADATA_MISSING") end
        local name=Templates.Public(info.name,"string")
        local icon=Templates.Public(info.iconID,"number")
        if not name or not icon then error("SPELL_METADATA_UNCONFIRMED") end
        row.name:SetText(name); row.icon:SetTexture(icon)
    end)
    row.metadataReady=ok
    if not ok then row.name:SetText(slot.label .. "?"); row.icon:SetTexture(nil) end
end

function View:ClearCooldown(row, text)
    row.duration=nil
    row.feeding=true
    row.cd:Clear(); row.cd:SetHideCountdownNumbers(true); row.cd:SetAlpha(0)
    row.feeding=false
    row.value:SetAlpha(1); row.value:SetText(text)
end

function View:PaintCooldown(row)
    local active=row.duration:IsActive()
    if type(active)~="boolean" then error("DURATION_ACTIVITY_UNCONFIRMED") end
    row.cd:SetAlphaFromBoolean(active,1,0)
    row.value:SetAlphaFromBoolean(active,0,1)
end

function View:Refresh()
    if not self.started then return end
    local key=Templates.Resolve()
    if key ~= "demonology" or not self.contextValid then
        for _, row in pairs(self.rows) do
            row.value:SetText("?")
            if row.icon then row.icon:SetTexture(nil); row.name:SetText("?"); row.metadataReady=false end
            if row.cd then self:ClearCooldown(row,"?") end
        end
        return
    end
    for _, slot in ipairs(A) do
        local row=self.rows[slot.key]
        local known,reason,effective=self:Availability(slot.spellID)
        self:RefreshMetadata(slot,row)
        row.sourceReason=reason
        if reason=="CONFIRMED_BASE_REPLACED" and row.metadataReady then
            -- Identity only: no base cooldown query, numeric bound or ready claim.
            self:ClearCooldown(row,"RPL")
        elseif known == nil then
            self:ClearCooldown(row,"?")
        elseif not known then
            self:ClearCooldown(row,"NA")
        elseif slot.spellID==1276452 and not row.metadataReady then
            self:ClearCooldown(row,"?"); row.sourceReason="ORIGINAL_ICON_UNCONFIRMED"
        elseif not row.styleReady then
            self:ClearCooldown(row,"?"); row.sourceReason="CD_STYLE_UNAVAILABLE"
        else
            local ok=pcall(function()
                local info=C_Spell.GetSpellCooldown(slot.spellID)
                if type(info) ~= "table" then error("COOLDOWN_METADATA_UNKNOWN") end
                local enabled=Templates.Public(info.isEnabled,"boolean")
                if enabled == nil then error("COOLDOWN_ENABLE_UNKNOWN") end
                if not enabled then self:ClearCooldown(row,"?"); row.sourceReason="DISABLED"; return end
                local duration=C_Spell.GetSpellCooldownDuration(slot.spellID,true)
                if type(duration) == "nil" then
                    local confirmed=Templates.PublicZeroCooldown(info)
                    self:ClearCooldown(row,confirmed and "OK" or "?")
                    row.sourceReason=confirmed and "PUBLIC_ZERO_COOLDOWN" or "NO_DURATION_UNCONFIRMED"
                    return
                end
                if type(duration)~="table" and type(duration)~="userdata" then error("DURATION_TYPE_UNSUPPORTED") end
                row.duration=nil; row.feeding=true
                row.cd:SetHideCountdownNumbers(false)
                row.cd:SetCooldownFromDurationObject(duration)
                row.duration=duration
                row.value:SetText("OK")
                self:PaintCooldown(row)
                row.feeding=false; row.sourceReason="CURRENT_NATIVE_DURATION"
            end)
            if not ok then self:ClearCooldown(row,"?"); row.sourceReason="CD_QUERY_OR_RENDER_UNCONFIRMED" end
        end
    end
end

-- Optional observation only. A blank aura slot never means a ready spell.
function View:BindAura(slot)
    if InCombatLockdown() or not self.container or not slot.spellID or slot.attempted then return false end
    slot.attempted=true
    slot.unknown:SetText("待显")
    local ok=pcall(function()
        local options={
            candidateFilters={includeSpellIDs={[slot.spellID]=true},excludeSpellIDs={}},
            initializeFrame=function(button)
                if slot.initialized then return end
                -- A delayed native callback must not move aura-button geometry in combat.
                if InCombatLockdown() then
                    slot.deferredButton=button
                    slot.initialized=false; slot.unknown:SetText("?"); slot.mask:SetAlpha(1); return
                end
                slot.deferredButton=nil
                local initialized=pcall(function()
                    button:SetSize(134,slot.order == 1 and 40 or 34)
                    button:SetAllPoints(slot.host.row)
                    local icon=button:CreateTexture(nil,"ARTWORK")
                    icon:SetSize(28,28); icon:SetPoint("LEFT",4,0); button:SetIcon(icon)
                    local name=button:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                    name:SetPoint("LEFT",36,0); name:SetWidth(48); name:SetWordWrap(false)
                    local path,_,flags=name:GetFont()
                    if path then name:SetFont(path,9,flags) end
                    button:SetSpellName(name)
                    local count=button:CreateFontString(nil,"OVERLAY",self.font)
                    count:SetPoint("CENTER",slot.host.cell,"CENTER")
                    local formatter=C_StringUtil.CreateNumericRuleFormatter()
                    formatter:SetBreakpoints({{threshold=0,format="%d",step=1,rounding=Enum.NumericRuleFormatRounding.Up}})
                    if slot.displayMode=="duration" then
                        button:SetDurationText(count,{textFormatter=formatter})
                    else
                        button:SetApplicationCount(count,{formatter=formatter})
                    end
                    slot.mask:SetFrameLevel(button:GetFrameLevel()+2)
                end)
                slot.initialized=initialized
                if not initialized then slot.unknown:SetText("?") end
                slot.mask:SetAlpha(initialized and 0 or 1)
            end,
        }
        slot.initializeFrame=options.initializeFrame
        self.container:AddAuraSlot("dash_demo_" .. slot.key,"HELPFUL",options)
    end)
    slot.registered=ok
    if not ok then slot.unknown:SetText("?"); slot.mask:SetAlpha(1) end
    return ok
end

function View:BuildResources()
    if InCombatLockdown() or self.resourcesBuilt then return end
    -- C1 target health and C2 soul shards are built by the original shell.
    -- Timing validation is opt-in in its own panel, never permanent C rows.
    self.resourcesBuilt=true
end

function View:Start()
    if self.started then self:Refresh(); return true end
    if self.failed or InCombatLockdown() then return false end
    self.started=true
    local ok=pcall(function()
        local loaded=C_AddOns.LoadAddOn("Blizzard_AuraContainer")
        if loaded ~= true and not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then error("AURA_ADDON_UNAVAILABLE") end
        self.container=CreateFrame("AuraContainer",nil,self.auras[1].host.row,"CustomAuraContainerTemplate")
        self.container:SetPoint("TOPLEFT",self.auras[1].host.row,"TOPLEFT")
        self.container:SetSize(1,1)
        self.container:SetUnit("player")
        for _, slot in ipairs(self.auras) do if slot.spellID then self:BindAura(slot) end end
        self.container:UpdateAllAuras()
    end)
    if not ok then
        self.failed=true
        for _,slot in ipairs(self.auras) do slot.mask:SetAlpha(1) end
        message("D列原生容器未就绪；保持问号，请保留首次结果。")
    end
    self:Refresh()
    return true
end

local IMP_NAMES={"野生小鬼","Wild Imps","Wild Imp"}
local IMP_NAME_SET={}; for _,name in ipairs(IMP_NAMES) do IMP_NAME_SET[name]=true end

function View:ScanImps()
    self.pendingImpID=nil; self.setupWhenSafe=false
    if Templates.Resolve() ~= "demonology" or not self.contextValid then message("当前不是恶魔术模板；未扫描。"); return end
    if self.auras[3].attempted then message("D3已尝试绑定；重载后才能更换。"); return end
    if InCombatLockdown() then
        self.lastImpScan="COMBAT_DEFER_REQUIRED"
        message("战斗中不扫描增益身份；使用 /dashdemo setup 预约本次脱战识别。")
        return
    end
    local found={}
    local queryErrors,fieldErrors,restricted=0,0,0
    local function inspect(aura)
        if type(aura)=="nil" then return end
        if not Templates.Public(aura,"table") then restricted=restricted+1; return end
        -- An inaccessible unrelated entry must not abort the entire scan.
        local ok,name,id=pcall(function()
            return Templates.Public(aura.name,"string"),Templates.Public(aura.spellId,"number")
        end)
        if not ok then fieldErrors=fieldErrors+1; return end
        if not name then restricted=restricted+1; return end
        if not IMP_NAME_SET[name] then return end
        if not id then restricted=restricted+1; return end
        if id<=0 or id>=2147483648 or id%1~=0 then fieldErrors=fieldErrors+1; return end
        found[id]=true
    end
    -- The pinned API takes unit first. It still requires a non-secret aura.
    if type(C_UnitAuras.GetAuraDataBySpellName)=="function" then
        for _,name in ipairs(IMP_NAMES) do
            local ok,aura=pcall(C_UnitAuras.GetAuraDataBySpellName,"player",name,"HELPFUL")
            if ok then inspect(aura) else queryErrors=queryErrors+1 end
        end
    end
    local ended,consecutiveErrors=false,0
    for index=1,255 do
        local ok,aura=pcall(C_UnitAuras.GetAuraDataByIndex,"player",index,"HELPFUL")
        if not ok then
            queryErrors=queryErrors+1; consecutiveErrors=consecutiveErrors+1
            if consecutiveErrors>=4 then break end
        else
            consecutiveErrors=0
            if type(aura)=="nil" then ended=true; break end
            inspect(aura)
        end
    end
    local candidate,count=nil,0
    for id in pairs(found) do candidate=id; count=count+1 end
    if count>1 then self.lastImpScan="AMBIGUOUS_PUBLIC_IDS"
    elseif count==0 then
        self.lastImpScan=(queryErrors>0 or fieldErrors>0 or restricted>0) and "ACCESS_OR_IDENTITY_UNCONFIRMED" or "NO_PUBLIC_NAME_MATCH"
    elseif not ended and consecutiveErrors==0 then self.lastImpScan="INDEX_LIMIT_UNCONFIRMED"
    else self.lastImpScan="PUBLIC_ID_FOUND" end
    if self.lastImpScan~="PUBLIC_ID_FOUND" then
        local reasons={AMBIGUOUS_PUBLIC_IDS="发现多个同名公开身份",ACCESS_OR_IDENTITY_UNCONFIRMED="接口读取失败或增益身份受限",
            NO_PUBLIC_NAME_MATCH="公开增益中没有匹配名称",INDEX_LIMIT_UNCONFIRMED="扫描未完整结束"}
        message("小鬼识别未完成：" .. reasons[self.lastImpScan] .. "（" .. self.lastImpScan .. "）；请保留本行与原BUFF。")
        return
    end
    self.pendingImpID=candidate
    message("脱战公开候选ID=" .. candidate .. "；/dashdemo bind 可登记，setup会继续绑定。")
end

-- Combat setup defers BOTH identity discovery and binding, once only.
function View:SetupImps()
    self.pendingImpID=nil; self.setupWhenSafe=false
    if Templates.Resolve() ~= "demonology" or not self.contextValid then message("当前不是恶魔术模板；未设置。"); return end
    if self.auras[3].attempted then message("D3本次已经尝试绑定；/dashdemo查看状态，勿重复设置。"); return end
    if InCombatLockdown() then
        self.setupWhenSafe=true; self.lastImpScan="QUEUED_UNTIL_COMBAT_END"
        message("已预约本次脱战后识别并绑定一次；结束战斗前请保留小鬼，不要内爆或虹吸。")
        return
    end
    self:ScanImps()
    if self.pendingImpID then self:BindImps() end
end

function View:BindImps()
    if InCombatLockdown() then message("请脱战后绑定D3。"); return end
    if Templates.Resolve() ~= "demonology" or not self.contextValid or not self.pendingImpID then
        self.pendingImpID=nil; message("没有本次恶魔术公开候选，请先 /dashdemo scan。"); return
    end
    local slot=self.auras[3]
    if slot.attempted then self.pendingImpID=nil; message("本次加载已经尝试绑定D3，请保留结果。"); return end
    slot.spellID=self.pendingImpID; self.pendingImpID=nil
    local bound=self:BindAura(slot)
    local rescanned=self.container and pcall(self.container.UpdateAllAuras,self.container)
    if not bound or not rescanned or slot.initialized == false then
        slot.unknown:SetText("?"); slot.mask:SetAlpha(1); message("D3绑定未成功，保持问号。"); return
    end
    message("D3已登记候选ID=" .. slot.spellID .. "；请对照原BUFF。登记不等于小鬼数量已验收。")
    local settings=impSettings(true)
    if settings then
        settings.wildImpsIdentity={schema=1,specID=266,interface=120105,spellID=slot.spellID,
            source="PUBLIC_NAME_SCAN_NATIVE_BIND"}
        message("已记住这次公开增益ID，重载后自动绑定；未保存层数或时长。")
    else message("原设置格式未确认，未覆盖；本次D3仍可核对，身份未保存。") end
end

function View:ResetImps()
    if InCombatLockdown() then message("请脱战后重置小鬼身份。"); return end
    local settings=impSettings(false)
    local previous=settings and settings.wildImpsIdentity
    if settings then settings.wildImpsIdentity=nil end
    local ok=pcall(ReloadUI)
    if not ok then
        if settings then settings.wildImpsIdentity=previous end
        message("重载未成功，已恢复原身份记录。")
    end
end

function View:Status()
    message("小鬼识别=" .. (self.lastImpScan or "NOT_REQUESTED") .. "；脱战预约=" .. tostring(self.setupWhenSafe==true))
    local layout=addon.SourceRows and addon.SourceRows.enabled and "DEMO-L6-SOURCES" or "DEMO-L5-BUFFS"
    message("模板=恶魔术，布局=" .. layout .. "；插件显示当前技能和增益状态。")
    local _,level=pcall(function() return Templates.Public(UnitLevel("player"),"number") end)
    message("角色等级=" .. (type(level)=="number" and tostring(level) or "?") ..
        "；A列NA为确认未学会，OK只代表自身CD结束；RPL表示当前动作已替换，原魔典不可用，未知为?。")
    for _,slot in ipairs(A) do
            local ok,learned=pcall(function() return Templates.Public(C_Spell.GetSpellLevelLearned(slot.spellID),"number") end)
            message(slot.label .. " id=" .. slot.spellID .. " known=" .. tostring(self.known[slot.spellID]) ..
                " 学习等级原生查询=" .. (ok and type(learned)=="number" and tostring(learned) or "?") ..
                " reason=" .. tostring(self.rows[slot.key].sourceReason))
    end
    for _,slot in ipairs(self.auras) do
        message("D" .. slot.order .. " id=" .. tostring(slot.spellID) .. " registered=" .. tostring(slot.registered) ..
            " initialized=" .. tostring(slot.initialized) .. "（不是存在/数量证明）")
    end
end

function Demo.Build(window,backdrop,font,rowTop)
    if InCombatLockdown() then error("DEMO_BUILD_IN_COMBAT") end
    local self=setmetatable({window=window,backdrop=backdrop,font=font,rowTop=rowTop,rows={},known={},auras={},contextValid=true},View)
    for order,slot in ipairs(A) do
        local row=self:Row(1,order,slot.key,slot.label)
        row.icon=row.row:CreateTexture(nil,"ARTWORK")
        row.icon:SetSize(30,30); row.icon:SetPoint("LEFT",4,0)
        row.name:ClearAllPoints(); row.name:SetPoint("LEFT",row.icon,"RIGHT",4,0)
        row.name:SetPoint("RIGHT",row.row,"RIGHT",-48,0); row.name:SetJustifyH("LEFT")
        do
            row.cd=CreateFrame("Cooldown",nil,row.cell,"CooldownFrameTemplate")
            row.cd:SetAllPoints(row.cell)
            row.cd:SetHideCountdownNumbers(true); row.cd:SetAlpha(0); row.cd.noCooldownCount=true
            -- Same native integer-up/font/ready presentation as Shadow A3-A6.
            row.styleReady=pcall(function()
                row.cd:SetDrawSwipe(false); row.cd:SetDrawBling(false); row.cd:SetDrawEdge(false)
                row.cd:SetCountdownFont(font)
                local text=row.cd:GetCountdownFontString()
                text:ClearAllPoints(); text:SetPoint("CENTER",row.cell,"CENTER")
                local formatter=C_StringUtil.CreateNumericRuleFormatter()
                formatter:SetBreakpoints({{threshold=0,format="%d",step=1,rounding=Enum.NumericRuleFormatRounding.Up}})
                row.cd:SetCountdownFormatter(formatter); row.cd:SetMinimumCountdownDuration(0)
            end)
            row.cd:SetAlpha(0)
            pcall(row.cd.HookScript,row.cd,"OnCooldownDone",function()
                if not row.feeding then self.refreshPending=true end
            end)
        end
    end
    -- B retains its target-effect meaning. This single-target profile needs no target aura.
    local bRow=CreateFrame("Frame",nil,window)
    bRow:SetSize(134,40); bRow:SetPoint("TOPLEFT",window,"TOPLEFT",150,-20)
    for order,config in ipairs(D) do
        local host=self:Row(4,order,"aura_" .. config.key,config.label)
        host.value:SetText(""); host.name:SetText("")
        local mask=CreateFrame("Frame",nil,host.row,"BackdropTemplate")
        mask:SetAllPoints(host.row); mask:SetBackdrop(backdrop); mask:SetBackdropColor(0.02,0.02,0.02,1)
        local label=mask:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        label:SetPoint("LEFT",4,0); label:SetText(config.label)
        local unknown=mask:CreateFontString(nil,"OVERLAY",font)
        unknown:SetPoint("CENTER",host.cell,"CENTER"); unknown:SetText(config.key=="imps" and "待绑" or "?")
        self.auras[order]={key=config.key,spellID=config.key=="imps" and savedImpIdentity() or config.spellID,
            order=order,host=host,mask=mask,unknown=unknown,displayMode=config.displayMode}
    end
    local separator=window:CreateTexture(nil,"OVERLAY")
    separator:SetColorTexture(1,1,1,1); separator:SetWidth(2)
    separator:SetPoint("TOPLEFT",window,"TOPLEFT",431,-20)
    separator:SetPoint("BOTTOMLEFT",window,"BOTTOMLEFT",431,18)
    window:SetWidth(578); window:SetHeight(Templates.profiles.demonology.height)
    local driver=CreateFrame("Frame",nil,window)
    local elapsed=0
    driver:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if self.refreshPending or elapsed >= 0.5 then self.refreshPending=false; elapsed=0; self:Refresh() end
        -- Consume only native duration activity between queries, never a Lua countdown.
        for _,row in pairs(self.rows) do
            if row.duration then
                if not pcall(self.PaintCooldown,self,row) then self:ClearCooldown(row,"?") end
            end
        end
    end)
    for _,event in ipairs({"PLAYER_SPECIALIZATION_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED","SPELLS_CHANGED"}) do driver:RegisterEvent(event) end
    for _,event in ipairs({"TRAIT_NODE_CHANGED","TRAIT_NODE_CHANGED_PARTIAL","TRAIT_NODE_ENTRY_UPDATED","TRAIT_TREE_CHANGED"}) do driver:RegisterEvent(event) end
    for _,event in ipairs({"SPELL_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES","SPELL_UPDATE_USES"}) do driver:RegisterEvent(event) end
    driver:RegisterEvent("PLAYER_REGEN_ENABLED")
    driver:SetScript("OnEvent",function(_,event,unit)
        if event=="PLAYER_REGEN_ENABLED" then
            if not self.failed and not InCombatLockdown() then
                -- A delayed initializeFrame may only fire once. Finish the
                -- existing slot after combat without registering it again.
                for _,slot in ipairs(self.auras) do
                    if slot.registered and slot.deferredButton then
                        slot.initializeFrame(slot.deferredButton)
                    end
                end
            end
            if self.setupWhenSafe then self.setupWhenSafe=false; self:SetupImps() end
            self.known={}; self:Refresh(); return
        end
        if event=="SPELL_UPDATE_COOLDOWN" or event=="SPELL_UPDATE_CHARGES" or event=="SPELL_UPDATE_USES" then
            self.refreshPending=true; return
        end
        local publicUnit=Templates.Public(unit,"string")
        if event == "PLAYER_SPECIALIZATION_CHANGED" and publicUnit and publicUnit ~= "player" then return end
        self.pendingImpID=nil
        -- Temporary spell replacements can fire SPELLS_CHANGED during normal combat.
        -- The queued request has no captured identity yet; discovery remains fresh at regen.
        if event~="SPELLS_CHANGED" then
            self.setupWhenSafe=false
        end
        self.known={}
        self:Refresh()
    end)
    SLASH_DASHDEMO1="/dashdemo"
    SlashCmdList.DASHDEMO=function(text)
        if text == "setup" then self:SetupImps()
        elseif text == "scan" then self:ScanImps()
        elseif text == "bind" then self:BindImps()
        elseif text == "reset" then self:ResetImps()
        else self:Status() end
    end
    return self,self.rows.dogs.row,bRow
end
