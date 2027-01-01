local MP = _G.MonetPlates
local floor = math.floor
local abs = math.abs
local unpack = unpack

local REACT_KEY = { "hostile", "neutral", "friendly", "player", "tapped" }

------------------------------------------------------------------------
-- Classificação da plate
------------------------------------------------------------------------
-- retorna: reação (1 hostil, 2 neutro, 3 amigável NPC, 4 amigável player, 5 tapped) e se a cor parece de classe
local function GetReaction(bar)
    local r, g, b = bar:GetStatusBarColor()
    if r > 0.9 and g < 0.2 and b < 0.2 then return 1, false end
    if r > 0.9 and g > 0.9 and b < 0.2 then return 2, false end
    if r < 0.2 and g > 0.9 and b < 0.2 then return 3, false end
    if r < 0.2 and g < 0.2 and b > 0.9 then return 4, false end
    if abs(r - g) < 0.1 and abs(g - b) < 0.1 then return 5, false end
    if r > 0.9 and g > 0.4 and b < 0.2 then return 2, false end
    return 1, true
end

local function UnitKey(rc, classLike, nm)
    if rc == 4 then return "friendlyPlayer" end
    if rc == 3 then return "friendlyNPC" end
    if classLike or (rc == 1 and nm and MP.classCache[nm]) then return "enemyPlayer" end
    return "enemyNPC"
end

-- 0 = sem ameaça, 1 = baixa, 2 = média, 3 = alta
-- Estado de ameaça como no ElvUI: 3 = aggro seguro, 2 = aggro inseguro, 1 = ganhando/perdendo, 0 = sem aggro, nil = sem informação
local function ThreatState(d)
    local unit
    if d.isTarget and UnitExists("target") then unit = "target"
    elseif d.hovered and UnitExists("mouseover") and UnitName("mouseover") == d.nm then unit = "mouseover" end
    if unit and UnitCanAttack("player", unit) and not UnitIsPlayer(unit) then
        local status = UnitThreatSituation("player", unit)
        if status then return status end
    end
    local t = d.threat
    if t:IsShown() then
        local r, g, b = t:GetVertexColor()
        if r > 0 then
            if g > 0 then
                if b > 0 then return 1 end
                return 2
            end
            return 3
        end
    elseif d.rc == 1 or d.rc == 2 then
        local r, g = d.oname:GetTextColor()
        if r > 0.5 and g < 0.5 then return 0 end
    end
end

-- Papel do jogador (para o modo automático): tank se tiver forma/postura/aura de tank
local TANK_BUFFS = { "Righteous Fury", "Bear Form", "Dire Bear Form", "Defensive Stance", "Frost Presence" }
local roleT, roleTank = 0, false
local function IsTank()
    local now = GetTime()
    if now - roleT > 1 then
        roleT = now; roleTank = false
        for _, n in ipairs(TANK_BUFFS) do
            if UnitBuff("player", n) then roleTank = true; break end
        end
    end
    return roleTank
end

local function Short(n)
    if n >= 1000000 then return string.format("%.1fm", n / 1000000) end
    if n >= 1000 then return string.format("%.1fk", n / 1000) end
    return string.format("%d", n)
end

local function Fit(fs, text, maxw)
    fs:SetText(text)
    if maxw and maxw > 0 and fs:GetStringWidth() > maxw then
        local len = #text
        while len > 1 do
            len = len - 1
            local b = text:byte(len + 1)
            if not (b and b >= 0x80 and b < 0xC0) then
                fs:SetText(text:sub(1, len) .. "...")
                if fs:GetStringWidth() <= maxw then break end
            end
        end
    end
end

------------------------------------------------------------------------
-- Cores
------------------------------------------------------------------------
local function BarColor(d, u)
    local db = MP.db
    local tcfg = db.threat
    local st = d.th
    if tcfg.mode ~= "OFF" and st and (d.rc == 1 or d.rc == 2)
        and (not tcfg.onlyInCombat or UnitAffectingCombat("player")) then
        local tank = tcfg.mode == "TANK" or (tcfg.mode == "AUTO" and IsTank())
        local c = tcfg.colors
        if tank then
            return st == 3 and c.good or (st == 2 and c.badTransition or (st == 1 and c.goodTransition or c.bad))
        else
            return st == 3 and c.bad or (st == 2 and c.goodTransition or (st == 1 and c.badTransition or c.good))
        end
    end
    if db.general.classColors and (d.rc == 1 or d.rc == 4) and d.nm then
        local cls = MP.classCache[d.nm]
        local cc = cls and RAID_CLASS_COLORS[cls]
        if cc then
            d.tmp = d.tmp or {}
            d.tmp[1], d.tmp[2], d.tmp[3], d.tmp[4] = cc.r, cc.g, cc.b, 1
            return d.tmp
        end
    end
    return MP.db.colors[REACT_KEY[d.rc]]
end

local function TextColor(d, u, cfg, bar)
    local mode = cfg.colorMode
    if mode == "REACTION" then
        return MP.db.colors[REACT_KEY[d.rc]]
    elseif mode == "CLASS" then
        local cls = d.nm and MP.classCache[d.nm]
        local cc = cls and RAID_CLASS_COLORS[cls]
        if cc then return { cc.r, cc.g, cc.b, 1 } end
        return MP.db.colors[REACT_KEY[d.rc]]
    elseif mode == "BAR" then
        return bar
    end
    return cfg.color
end

------------------------------------------------------------------------
-- Cast bar
------------------------------------------------------------------------
local function UnitFor(d)
    if d.isTarget and UnitExists("target") then return "target" end
    if d.hovered and UnitExists("mouseover") and UnitName("mouseover") == d.nm then return "mouseover" end
end

local function UpdateCast(d, u)
    local cfg = u.castbar
    local cb, c = d.cb, d.c
    local active, mn, mx, v, icon, shielded, sname, channel
    if cfg.enabled and not d.only then
        if cb:IsShown() then
            mn, mx = cb:GetMinMaxValues(); v = cb:GetValue()
            if mx and mx > mn then
                active = true; icon = d.cicon:GetTexture(); shielded = d.shield:IsShown()
                channel = d.lastV and v < d.lastV - 0.0001 or d.channel
            end
        end
        local unit = UnitFor(d)
        if unit then
            local n, _, _, tex, st, en, _, _, ni = UnitCastingInfo(unit)
            local ch = false
            if not n then n, _, _, tex, st, en, _, ni = UnitChannelInfo(unit); ch = true end
            if n and st and en then
                sname = n
                if not active then
                    active = true; channel = ch; icon = tex; shielded = ni and true or false
                    mn, mx = 0, (en - st) / 1000
                    local el = GetTime() - st / 1000
                    v = ch and (mx - el) or el
                    d.fromUnit = true
                end
            end
        end
    end

    if active then
        if not d.casting then
            d.casting = true; d.lastV = nil; d.channel = false; d.spellName = nil; d.cstate = nil
            c:Show()
        end
        if channel then d.channel = true end
        d.lastV = v

        if mn ~= d.cmn or mx ~= d.cmx then c.sb:SetMinMaxValues(mn, mx); d.cmn = mn; d.cmx = mx end
        c.sb:SetValue(v)

        if icon ~= d.ctex then c.icon:SetTexture(icon); d.ctex = icon end

        local state = shielded and 2 or 1
        if state ~= d.cstate then
            c.sb:SetStatusBarColor(unpack(state == 2 and cfg.colors.shielded or cfg.colors.cast))
            d.cstate = state
        end

        if cfg.spell.enabled then
            sname = sname or (UnitFor(d) and (UnitCastingInfo(UnitFor(d)) or UnitChannelInfo(UnitFor(d))))
            if sname and sname ~= d.spellName then
                d.spellName = sname
                c.spell:SetText(sname)
                c.spell:SetTextColor(unpack(cfg.spell.color))
            end
        end

        if cfg.timer.enabled then
            local remaining = d.channel and (v - mn) or (mx - v)
            if remaining < 0 then remaining = 0 end
            local tt, dd = cfg.timer.threshold, cfg.timer.decimals
            if cfg.timer.format == "BOTH" then
                c.time:SetText(MP.FormatTime(remaining, tt, dd) .. " / " .. MP.FormatTime(mx - mn, tt, dd))
            else
                c.time:SetText(MP.FormatTime(remaining, tt, dd))
            end
            c.time:SetTextColor(unpack(cfg.timer.color))
        end
        if not c:IsShown() then c:Show() end
    elseif d.casting then
        d.casting = false
        c:Hide()
    end
end

------------------------------------------------------------------------
-- Update por frame
------------------------------------------------------------------------
local function UpdatePlate(d, tname)
    local db = MP.db
    local g = db.general
    local plate, f = d.plate, d.f

    local nm = d.oname:GetText()
    local lv = d.olevel:GetText()
    local isBoss = d.oboss:IsShown() and true or false
    if nm ~= d.nm or lv ~= d.lv or isBoss ~= d.isBoss then
        d.nm = nm; d.lv = lv; d.isBoss = isBoss
        d.textDirty = true; d.colorDirty = true
    end

    local rc, classLike = GetReaction(d.hb)
    local ukey = UnitKey(rc, classLike, nm)
    if ukey ~= d.layKey or ukey ~= d.ukey then
        d.ukey = ukey
        MP:LayoutPlate(d)
    end
    local u = db.units[ukey]
    local th = ThreatState(d)
    local tk = (IsTank() and 1 or 0) + (UnitAffectingCombat("player") and 2 or 0)
    if rc ~= d.rc or th ~= d.th or tk ~= d.tk then d.rc = rc; d.th = th; d.tk = tk; d.colorDirty = true end

    d.visible = u.show
    if u.show then
        if not f:IsShown() then f:Show() end
    else
        if f:IsShown() then f:Hide() end
        return
    end

    local isTarget = (tname and nm == tname and plate:GetAlpha() > 0.99) and true or false
    local hovered = d.over:IsShown() and true or false
    if isTarget ~= d.isTarget or hovered ~= d.hovered then
        d.isTarget = isTarget; d.hovered = hovered
        MP.ApplyLook(d)
        d.posDirty = true
    end

    MP.SetLevel(d, (isTarget and 1600 or (d.only and 10 or 800)) + (d.id % 60) * 12)

    if d.aura then MP.SetAuraStrata(d, isTarget and "MEDIUM" or "BACKGROUND") end

    local sc = g.scale * u.scale * (isTarget and g.targetScale or 1)
    if sc ~= d.sc then d.sc = sc; f:SetScale(sc); d.posDirty = true end
    local alpha = isTarget and g.targetAlpha or (tname and g.otherAlpha or 1)
    if alpha ~= d.alpha then d.alpha = alpha; f:SetAlpha(alpha) end

    -- vida
    local mn, mx = d.hb:GetMinMaxValues()
    local v = d.hb:GetValue()
    if mn ~= d.mn or mx ~= d.mx then d.sb:SetMinMaxValues(mn, mx); d.mn = mn; d.mx = mx; d.hpDirty = true end
    if v ~= d.v then d.sb:SetValue(v); d.v = v; d.hpDirty = true end

    -- cores
    if d.colorDirty then
        local c = BarColor(d, u)
        d.sb:SetStatusBarColor(c[1], c[2], c[3], c[4] or 1)
        local nc = TextColor(d, u, u.name, c)
        d.name:SetTextColor(nc[1], nc[2], nc[3], nc[4] or 1)
        local lc
        if u.level.colorMode == "GAME" then
            local r, gg, b = d.olevel:GetTextColor()
            lc = { r, gg, b, 1 }
        else
            lc = TextColor(d, u, u.level, c)
        end
        if d.isBoss then lc = { 1, 0.1, 0.1, 1 } end
        d.level:SetTextColor(lc[1], lc[2], lc[3], lc[4] or 1)
        local hc = TextColor(d, u, u.hptext, c)
        d.hp:SetTextColor(hc[1], hc[2], hc[3], hc[4] or 1)
        d.colorDirty = false
    end

    -- textos
    if d.textDirty then
        if u.name.enabled or d.only then Fit(d.name, nm or "", u.name.maxWidth) end
        if u.level.enabled and not d.only then d.level:SetText(d.isBoss and "??" or (lv or "")) end
        d.textDirty = false
    end

    if d.only then
        if u.raid.enabled and d.oraid:IsShown() then
            d.raid:SetTexCoord(d.oraid:GetTexCoord()); d.raid:Show()
        else
            d.raid:Hide()
        end
        d.elite:Hide(); d.boss:Hide()
        if d.aura then d.aura:Hide() end
        return
    end

    if d.hpDirty then
        local cfg = u.hptext
        if cfg.enabled then
            local fm = cfg.format
            local pct = (d.mx and d.mx > 0) and (d.v / d.mx * 100) or 0
            if fm == "CURRENT" then d.hp:SetText(Short(d.v))
            elseif fm == "CURMAX" then d.hp:SetText(Short(d.v) .. " / " .. Short(d.mx))
            elseif fm == "CURPCT" then d.hp:SetFormattedText("%s - %d%%", Short(d.v), pct)
            else d.hp:SetFormattedText("%d%%", pct) end
        end
        d.hpDirty = false
    end

    -- ícones
    if u.raid.enabled and d.oraid:IsShown() then
        d.raid:SetTexCoord(d.oraid:GetTexCoord()); d.raid:Show()
    else
        d.raid:Hide()
    end
    if u.elite.enabled then
        if d.isBoss and u.elite.showBoss then d.boss:Show(); d.elite:Hide()
        elseif d.isBoss or d.oelite:IsShown() then d.elite:Show(); d.boss:Hide()
        else d.elite:Hide(); d.boss:Hide() end
    else
        d.elite:Hide(); d.boss:Hide()
    end

    UpdateCast(d, u)

    local now = GetTime()
    if now - d.auraT > 0.1 then
        d.auraT = now
        MP:UpdateAuras(d)
    end
end

MP.UpdatePlate = UpdatePlate
