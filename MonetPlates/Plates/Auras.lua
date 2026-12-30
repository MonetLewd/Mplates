local MP = _G.MonetPlates
local GetTime, UnitGUID, UnitAura, UnitName, UnitExists = GetTime, UnitGUID, UnitAura, UnitName, UnitExists
local pairs, ipairs, min, abs, floor = pairs, ipairs, math.min, math.abs, math.floor

local cache = {}     -- cache[guid][key] = entrada
local learned = {}   -- spellID -> duração aprendida via UnitAura
local nameGuids = {} -- nome -> { guid = tempo }
local pGUID
local FILTERS = { "HARMFUL", "HELPFUL" }

local function Key(id, src) return tostring(id) .. ":" .. tostring(src) end

local function Touch(guid, name)
    if not name then return end
    local s = nameGuids[name]
    if not s then s = {}; nameGuids[name] = s end
    s[guid] = GetTime()
end

------------------------------------------------------------------------
-- Coleta de dados
------------------------------------------------------------------------
local function ScanUnit(unit)
    local guid = UnitGUID(unit)
    if not guid then return end
    local t = {}
    for fi = 1, 2 do
        local filter = FILTERS[fi]
        local debuff = (fi == 1)
        for i = 1, 40 do
            local name, _, icon, count, dtype, dur, exp, caster, _, _, id = UnitAura(unit, i, filter)
            if not name then break end
            if id and dur and dur > 0 then learned[id] = dur end
            if icon then MP.spellIcons[name:lower()] = icon; if id then MP.spellIcons[id] = icon end end
            local cg = caster and UnitGUID(caster)
            t[Key(id or name, cg)] = {
                id = id, name = name, icon = icon, count = count or 0,
                dur = dur or 0, exp = exp or 0, dtype = dtype, debuff = debuff,
                mine = (caster == "player"),
            }
        end
    end
    cache[guid] = t
    Touch(guid, UnitName(unit))
end

local function OnCombatLog(...)
    local _, sub, src, _, _, dst, dstName, _, id, name, _, auraType, amount = ...
    if not dst or not id then return end
    if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH"
        or sub == "SPELL_AURA_APPLIED_DOSE" or sub == "SPELL_AURA_REMOVED_DOSE" then
        local t = cache[dst]
        if not t then t = {}; cache[dst] = t end
        local k = Key(id, src)
        local e = t[k]
        if not e then
            local icon = select(3, GetSpellInfo(id))
            if icon then MP.spellIcons[id] = icon; if name then MP.spellIcons[name:lower()] = icon end end
            e = { id = id, name = name, icon = icon, count = 1, dur = learned[id] or 0, exp = 0,
                debuff = (auraType == "DEBUFF"), mine = (src == pGUID) }
            t[k] = e
        end
        if e.dur == 0 and learned[id] then e.dur = learned[id] end
        if sub == "SPELL_AURA_APPLIED_DOSE" or sub == "SPELL_AURA_REMOVED_DOSE" then
            e.count = amount or e.count
        end
        if e.dur > 0 and sub ~= "SPELL_AURA_REMOVED_DOSE" then e.exp = GetTime() + e.dur end
        Touch(dst, dstName)
    elseif sub == "SPELL_AURA_REMOVED" then
        local t = cache[dst]
        if t then t[Key(id, src)] = nil end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
ev:RegisterEvent("PLAYER_FOCUS_CHANGED")
ev:RegisterEvent("UNIT_AURA")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(_, event, a1, a2, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if a2 == "UNIT_DIED" then
            local dst = select(4, ...)
            if dst then cache[dst] = nil end
        else
            OnCombatLog(a1, a2, ...)
        end
    elseif event == "UNIT_AURA" then
        if a1 == "target" or a1 == "focus" or a1 == "mouseover" then ScanUnit(a1) end
    elseif event == "PLAYER_TARGET_CHANGED" then
        if UnitExists("target") then ScanUnit("target") end
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        if UnitExists("mouseover") then ScanUnit("mouseover") end
    elseif event == "PLAYER_FOCUS_CHANGED" then
        if UnitExists("focus") then ScanUnit("focus") end
    elseif event == "PLAYER_ENTERING_WORLD" then
        pGUID = UnitGUID("player")
        for k in pairs(cache) do cache[k] = nil end
    end
end)

------------------------------------------------------------------------
-- Descobre o GUID de uma plate
------------------------------------------------------------------------
local function Resolve(d)
    if d.isTarget then
        d.guid = UnitGUID("target"); return d.guid
    end
    if d.hovered and UnitExists("mouseover") and UnitName("mouseover") == d.nm then
        d.guid = UnitGUID("mouseover"); return d.guid
    end
    if d.guid then return d.guid end
    -- fallback por nome: só se não houver outra plate visível com o mesmo nome
    if d.nm then
        for plate, o in pairs(MP.plates) do
            if o ~= d and plate:IsShown() and o.nm == d.nm then return nil end
        end
    end
    local set = d.nm and nameGuids[d.nm]
    if set then
        local only, n = nil, 0
        for g in pairs(set) do
            if cache[g] and next(cache[g]) then n = n + 1; only = g end
        end
        if n == 1 then return only end
    end
end

------------------------------------------------------------------------
-- Ícones
------------------------------------------------------------------------
local ALIGN = {
    CENTER = { "BOTTOM", "TOP" },
    LEFT = { "BOTTOMLEFT", "TOPLEFT" },
    RIGHT = { "BOTTOMRIGHT", "TOPRIGHT" },
}

MP.spellIcons = MP.spellIcons or {}

local function Style(ic, a)
    ic:SetWidth(a.size); ic:SetHeight(a.size)
    local b = a.borderSize
    ic.border:ClearAllPoints()
    if b > 0 then
        ic.border:SetPoint("TOPLEFT", -b, b); ic.border:SetPoint("BOTTOMRIGHT", b, -b)
        ic.border:SetBackdrop({ edgeFile = MP.BLANK, edgeSize = b })
    else
        ic.border:SetBackdrop(nil)
    end
    for _, pair in ipairs({ { ic.timer, a.timer }, { ic.stack, a.stacks } }) do
        local fs, cfg = pair[1], pair[2]
        MP:SetFont(fs, cfg)
        fs:ClearAllPoints()
        fs:SetPoint(cfg.point, ic, cfg.relPoint, cfg.x, cfg.y)
        if cfg.enabled then fs:Show() else fs:Hide() end
    end
    if not a.cooldown then ic.sw:Hide() end
end

local function CreateIcon(c, a)
    local ic = CreateFrame("Frame", nil, c)
    local lvl = ic:GetFrameLevel()
    ic.tex = ic:CreateTexture(nil, "ARTWORK")
    ic.tex:SetAllPoints(); ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- sem frame Cooldown (o swipe nativo piscava): escurecimento próprio, atualizado por código
    ic.sw = ic:CreateTexture(nil, "OVERLAY")
    ic.sw:SetTexture("Interface\\Buttons\\WHITE8X8"); ic.sw:SetVertexColor(0, 0, 0, 0.6)
    ic.sw:SetPoint("TOPLEFT", ic, "TOPLEFT"); ic.sw:SetPoint("TOPRIGHT", ic, "TOPRIGHT"); ic.sw:Hide()
    ic.border = CreateFrame("Frame", nil, ic); ic.border:SetFrameLevel(lvl + 3)
    ic.top = CreateFrame("Frame", nil, ic); ic.top:SetFrameLevel(lvl + 5)
    ic.timer = ic.top:CreateFontString(nil, "OVERLAY"); ic.timer:SetFont(STANDARD_TEXT_FONT, 9)
    ic.stack = ic.top:CreateFontString(nil, "OVERLAY"); ic.stack:SetFont(STANDARD_TEXT_FONT, 9)
    Style(ic, a)
    return ic
end

function MP:LayoutAuras(d)
    local a = self.db.units[d.ukey or "enemyNPC"].auras
    local c = d.aura
    if not c then
        c = CreateFrame("Frame", nil, d.f)
        c:SetFrameLevel((d.lvBase or d.f:GetFrameLevel()) + 5)
        c.icons = {}
        c.acc = 0
        c:SetScript("OnUpdate", function(self, el)
            if not self.fast then return end
            self.acc = self.acc + el
            if self.acc < 0.03 then return end
            self.acc = 0
            local t = GetTime()
            local cfg = self.cfg
            for _, ic in ipairs(self.icons) do
                if ic.exp and ic:IsShown() then ic.timer:SetText(MP.FormatTime(ic.exp - t, cfg.threshold, cfg.decimals)) end
            end
        end)
        d.aura = c
    end
    local al = ALIGN[a.align] or ALIGN.CENTER
    c:ClearAllPoints()
    c:SetPoint(al[1], d.f, al[2], a.x, a.y)
    c:SetHeight(a.size); c:SetWidth(1)
    for _, ic in ipairs(c.icons) do Style(ic, a) end
    d.auraT = 0
end

local list = {}
local now = 0
local function cmp(x, y)
    if x.mine ~= y.mine then return x.mine end
    local rx = x.exp == 0 and 1e9 or (x.exp - now)
    local ry = y.exp == 0 and 1e9 or (y.exp - now)
    if rx ~= ry then return rx < ry end
    if (x.id or 0) ~= (y.id or 0) then return (x.id or 0) < (y.id or 0) end
    return (x.name or "") < (y.name or "")
end


function MP:UpdateAuras(d)
    local a = self.db.units[d.ukey or "enemyNPC"].auras
    local c = d.aura
    if not a.enabled or d.only or not d.visible then
        if c then c:Hide() end
        return
    end
    if not c then self:LayoutAuras(d); c = d.aura end

    local guid = Resolve(d)
    local t = guid and cache[guid]
    if not t then c:Hide() return end

    now = GetTime()
    local bl, n = a.blacklist, 0
    for k, e in pairs(t) do
        if e.exp > 0 and e.exp <= now then
            t[k] = nil
        else
            local ok
            if e.debuff then ok = a.showDebuffs else ok = a.showBuffs end
            if ok and not e.mine and ((e.debuff and a.ownDebuffs) or (not e.debuff and a.ownBuffs)) then ok = false end
            if ok and a.hideNoDuration and e.dur == 0 then ok = false end
            if ok and a.maxDuration > 0 and e.dur > a.maxDuration then ok = false end
            if ok and e.name and (bl[e.name:lower()] or (e.id and bl[e.id])) then ok = false end
            if ok then n = n + 1; list[n] = e end
        end
    end
    for i = n + 1, #list do list[i] = nil end
    if n == 0 then c:Hide() return end
    table.sort(list, cmp)

    c.cfg = a.timer
    c.fast = a.timer.enabled and (a.timer.decimals or 1) >= 2 and (a.timer.threshold or 0) > 0
    local m = min(n, a.max)
    c:SetWidth(m * a.size + (m - 1) * a.spacing)
    c:Show()
    for i = 1, m do
        local ic = c.icons[i]
        if not ic then ic = CreateIcon(c, a); c.icons[i] = ic end
        local e = list[i]
        ic:ClearAllPoints()
        ic:SetPoint("TOPLEFT", c, "TOPLEFT", (i - 1) * (a.size + a.spacing), 0)
        if ic.texKey ~= e.icon then ic.tex:SetTexture(e.icon); ic.texKey = e.icon end
        if a.borderSize > 0 then
            local r, g, b = 0, 0, 0
            if e.debuff and a.colorByType and DebuffTypeColor then
                local col = DebuffTypeColor[e.dtype or "none"] or DebuffTypeColor["none"]
                r, g, b = col.r, col.g, col.b
            end
            local bk = r + g * 10 + b * 100
            ic.border:SetBackdropBorderColor(r, g, b, 1)
        end
        if a.cooldown and e.exp > 0 and e.dur > 0 then
            local frac = (now - (e.exp - e.dur)) / e.dur
            if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
            local h = floor(a.size * frac * 2 + 0.5) / 2
            if h < 0.5 then ic.sw:Hide() else
                if ic.swH ~= h then ic.sw:SetHeight(h); ic.swH = h end
                if not ic.sw:IsShown() then ic.sw:Show() end
            end
        elseif ic.sw:IsShown() then
            ic.sw:Hide(); ic.swH = nil
        end
        if a.timer.enabled and e.exp > 0 then
            ic.exp = e.exp
            ic.timer:SetText(MP.FormatTime(e.exp - now, a.timer.threshold, a.timer.decimals))
            ic.timer:SetTextColor(unpack(a.timer.color))
        else
            ic.exp = nil
            ic.timer:SetText("")
        end
        if a.stacks.enabled and e.count > 1 then
            ic.stack:SetText(e.count)
            ic.stack:SetTextColor(unpack(a.stacks.color))
        else
            ic.stack:SetText("")
        end
        ic:Show()
    end
    for i = m + 1, #c.icons do c.icons[i]:Hide() end
end
