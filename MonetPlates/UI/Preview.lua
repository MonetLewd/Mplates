local MP = _G.MonetPlates
local unpack, max, min = unpack, math.max, math.min

local pv
local SAMPLE = {
    "Interface\\Icons\\Spell_Shadow_AbominationExplosion",
    "Interface\\Icons\\Spell_Shadow_CurseOfSargeras",
    "Interface\\Icons\\Spell_Holy_PowerWordShield",
}
local DEBUFF = { { 0.2, 0.6, 1 }, { 0.6, 0, 1 }, { 0, 0, 0 } }
local TIMES = { "12", "8", "24" }

local function Build()
    local T, Paint, FS = MP.THEME, MP.Paint, MP.UIFS
    pv = CreateFrame("Frame", "MonetPlatesPreview", UIParent)
    pv:SetWidth(360); pv:SetHeight(250); pv:SetFrameStrata("HIGH")
    Paint(pv, T.bg, T.border)
    pv.title = FS(pv, 14, T.accent); pv.title:SetPoint("TOPLEFT", 14, -12)
    pv.sub = FS(pv, 11, T.muted); pv.sub:SetPoint("TOPRIGHT", -14, -14)
    local stage = CreateFrame("Frame", nil, pv)
    stage:SetPoint("TOPLEFT", 10, -38); stage:SetPoint("BOTTOMRIGHT", -10, 10)
    Paint(stage, { 0.1, 0.12, 0.15, 1 }, T.border)
    pv.stage = stage

    local m = CreateFrame("Frame", nil, stage)
    m:SetFrameLevel(stage:GetFrameLevel() + 2)
    pv.m = m
    m.bg = m:CreateTexture(nil, "BACKGROUND"); m.bg:SetAllPoints()
    m.sb = CreateFrame("StatusBar", nil, m); m.sb:SetAllPoints(); m.sb:SetFrameLevel(m:GetFrameLevel() + 1)
    m.sb:SetMinMaxValues(0, 1); m.sb:SetValue(0.65)
    m.border = CreateFrame("Frame", nil, m); m.border:SetFrameLevel(m:GetFrameLevel() + 3)
    m.top = CreateFrame("Frame", nil, m); m.top:SetFrameLevel(m:GetFrameLevel() + 6)
    m.name = m.top:CreateFontString(nil, "OVERLAY"); m.name:SetFont(STANDARD_TEXT_FONT, 11)
    m.level = m.top:CreateFontString(nil, "OVERLAY"); m.level:SetFont(STANDARD_TEXT_FONT, 10)
    m.hp = m.top:CreateFontString(nil, "OVERLAY"); m.hp:SetFont(STANDARD_TEXT_FONT, 9)
    m.raid = m.top:CreateTexture(nil, "OVERLAY")
    m.raid:SetTexture([[Interface\TargetingFrame\UI-RaidTargetingIcons]]); m.raid:SetTexCoord(0, 0.25, 0, 0.25)
    m.elite = m.top:CreateTexture(nil, "OVERLAY"); m.elite:SetTexture([[Interface\Tooltips\EliteNameplateIcon]])

    local c = CreateFrame("Frame", nil, m)
    c:SetFrameLevel(m:GetFrameLevel() + 1); m.c = c
    c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints()
    c.sb = CreateFrame("StatusBar", nil, c); c.sb:SetAllPoints(); c.sb:SetFrameLevel(c:GetFrameLevel() + 1)
    c.sb:SetMinMaxValues(0, 1); c.sb:SetValue(0.6)
    c.border = CreateFrame("Frame", nil, c); c.border:SetFrameLevel(c:GetFrameLevel() + 3)
    c.ibg = c:CreateTexture(nil, "BACKGROUND")
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); c.icon:SetTexture(SAMPLE[1])
    c.iborder = CreateFrame("Frame", nil, c); c.iborder:SetFrameLevel(c:GetFrameLevel() + 3)
    c.top = CreateFrame("Frame", nil, c); c.top:SetFrameLevel(c:GetFrameLevel() + 6)
    c.spell = c.top:CreateFontString(nil, "OVERLAY"); c.spell:SetFont(STANDARD_TEXT_FONT, 9)
    c.time = c.top:CreateFontString(nil, "OVERLAY"); c.time:SetFont(STANDARD_TEXT_FONT, 9)

    local ac = CreateFrame("Frame", nil, m)
    ac:SetFrameLevel(m:GetFrameLevel() + 5); ac.icons = {}; m.aura = ac
    for i = 1, 3 do
        local ic = CreateFrame("Frame", nil, ac)
        ic.tex = ic:CreateTexture(nil, "ARTWORK"); ic.tex:SetAllPoints(); ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ic.tex:SetTexture(SAMPLE[i])
        ic.border = CreateFrame("Frame", nil, ic); ic.border:SetFrameLevel(ic:GetFrameLevel() + 2)
        ic.top = CreateFrame("Frame", nil, ic); ic.top:SetFrameLevel(ic:GetFrameLevel() + 4)
        ic.timer = ic.top:CreateFontString(nil, "OVERLAY"); ic.timer:SetFont(STANDARD_TEXT_FONT, 9)
        ic.stack = ic.top:CreateFontString(nil, "OVERLAY"); ic.stack:SetFont(STANDARD_TEXT_FONT, 9)
        ac.icons[i] = ic
    end
end

local LABEL = { friendlyPlayer = "Friendly Player", friendlyNPC = "Friendly NPC", enemyPlayer = "Enemy Player", enemyNPC = "Enemy NPC" }

local function Refresh()
    if not pv or not pv:IsShown() then return end
    local db = MP.db
    local key = MP.previewKey or "enemyNPC"
    local u = db.units[key]
    local h, cb, a = u.health, u.castbar, u.auras
    local only = u.nameOnly
    local m, c, ac = pv.m, pv.m.c, pv.m.aura
    local ApplyBorder, PlaceText, PlaceIcon = MP.ApplyBorder, MP.PlaceText, MP.PlaceIcon

    pv.title:SetText(MP:L("Live preview"))
    pv.sub:SetText(MP:L(LABEL[key]))

    local _, class = UnitClass("player")
    local cc = class and RAID_CLASS_COLORS[class]
    local bar
    if key == "friendlyNPC" then bar = h.colors.friendly
    elseif key == "friendlyPlayer" then bar = h.colors.player
    elseif key == "enemyPlayer" and db.general.classColors and cc then bar = { cc.r, cc.g, cc.b, 1 }
    else bar = h.colors.hostile end
    local reaction = (key == "friendlyNPC" and h.colors.friendly) or (key == "friendlyPlayer" and h.colors.player) or h.colors.hostile
    local function PC(cfg)
        local mode = cfg.colorMode
        if mode == "GAME" then return { 1, 0.82, 0, 1 } end
        if mode == "REACTION" then return reaction end
        if mode == "CLASS" then return cc and { cc.r, cc.g, cc.b, 1 } or reaction end
        if mode == "BAR" then return bar end
        return cfg.color
    end

    -- barra de vida
    m:SetWidth(h.width); m:SetHeight(h.height)
    m.sb:SetStatusBarTexture(MP:Fetch("statusbar", h.texture)); m.sb:SetStatusBarColor(unpack(bar))
    m.bg:SetTexture(MP:Fetch("statusbar", h.bgTexture)); m.bg:SetVertexColor(unpack(h.bgColor))
    ApplyBorder(m.border, m, h.border, h.borderSize, h.borderColor)
    if only then m.sb:Hide(); m.bg:Hide(); m.border:Hide() else m.sb:Show(); m.bg:Show(); m.border:Show() end

    -- textos
    local ncfg = u.name
    if only then ncfg = setmetatable({ point = "CENTER", relPoint = "CENTER", x = 0, y = 0, enabled = true }, { __index = u.name }) end
    PlaceText(m.name, ncfg, m)
    m.name:SetText(key:find("Player") and UnitName("player") or "Training Dummy")
    local nc = PC(u.name); m.name:SetTextColor(unpack(nc))
    PlaceText(m.level, u.level, m); m.level:SetText("80"); m.level:SetTextColor(unpack(PC(u.level)))
    PlaceText(m.hp, u.hptext, m)
    local f = u.hptext.format
    m.hp:SetText(f == "CURRENT" and "65k" or f == "CURMAX" and "65k / 100k" or f == "CURPCT" and "65k - 65%" or "65%")
    m.hp:SetTextColor(unpack(PC(u.hptext)))
    PlaceIcon(m.raid, u.raid, m); PlaceIcon(m.elite, u.elite, m); MP.SetEliteStyle(m.elite, u.elite.style)
    if only then
        m.level:Hide(); m.hp:Hide(); m.raid:Hide(); m.elite:Hide()
    else
        if u.raid.enabled then m.raid:Show() else m.raid:Hide() end
        if u.elite.enabled then m.elite:Show() else m.elite:Hide() end
    end

    -- cast bar
    local showCast = cb.enabled and not only
    c:ClearAllPoints()
    c:SetPoint("TOP", m, "BOTTOM", cb.x, -cb.spacing + cb.y)
    local cw = cb.width > 0 and cb.width or h.width
    c:SetWidth(max(20, cw)); c:SetHeight(max(6, cb.height))
    c.sb:SetStatusBarTexture(MP:Fetch("statusbar", cb.texture)); c.sb:SetStatusBarColor(unpack(cb.colors.cast))
    c.bg:SetTexture(MP:Fetch("statusbar", cb.bgTexture)); c.bg:SetVertexColor(unpack(cb.bgColor))
    ApplyBorder(c.border, c, cb.border, cb.borderSize, cb.borderColor)
    local ic = cb.icon
    c.icon:ClearAllPoints(); c.ibg:ClearAllPoints()
    if ic.enabled then
        c.icon:SetWidth(ic.size); c.icon:SetHeight(ic.size)
        local gap = ic.gap + cb.borderSize
        if ic.position == "RIGHT" then c.icon:SetPoint("BOTTOMLEFT", c, "BOTTOMRIGHT", gap + ic.x, ic.y)
        else c.icon:SetPoint("BOTTOMRIGHT", c, "BOTTOMLEFT", -gap + ic.x, ic.y) end
        c.ibg:SetAllPoints(c.icon); c.ibg:SetTexture(MP:Fetch("statusbar", cb.bgTexture)); c.ibg:SetVertexColor(unpack(cb.bgColor))
        c.icon:Show(); c.ibg:Show()
        ApplyBorder(c.iborder, c.icon, cb.border, cb.borderSize, cb.borderColor)
    else
        c.icon:Hide(); c.ibg:Hide(); c.iborder:SetBackdrop(nil)
    end
    PlaceText(c.spell, cb.spell, c); c.spell:SetText("Shadow Bolt"); c.spell:SetTextColor(unpack(cb.spell.color))
    PlaceText(c.time, cb.timer, c); c.time:SetText(cb.timer.format == "BOTH" and "1.4 / 3.0" or "1.4"); c.time:SetTextColor(unpack(cb.timer.color))
    if showCast then c:Show() else c:Hide() end

    -- auras
    local ALIGN = { CENTER = { "BOTTOM", "TOP" }, LEFT = { "BOTTOMLEFT", "TOPLEFT" }, RIGHT = { "BOTTOMRIGHT", "TOPRIGHT" } }
    local list = {}
    if a.enabled and not only then
        if a.showDebuffs then list[#list + 1] = 1; list[#list + 1] = 2 end
        if a.showBuffs then list[#list + 1] = 3 end
    end
    ac:ClearAllPoints()
    local al = ALIGN[a.align] or ALIGN.CENTER
    ac:SetPoint(al[1], m, al[2], a.x, a.y)
    local n = min(#list, a.max)
    ac:SetHeight(a.size); ac:SetWidth(max(1, n * a.size + max(0, n - 1) * a.spacing))
    for i = 1, 3 do
        local icn = ac.icons[i]
        if i <= n then
            local idx = list[i]
            icn:SetWidth(a.size); icn:SetHeight(a.size)
            icn:ClearAllPoints(); icn:SetPoint("TOPLEFT", ac, "TOPLEFT", (i - 1) * (a.size + a.spacing), 0)
            icn.tex:SetTexture(SAMPLE[idx])
            local b = a.borderSize
            icn.border:ClearAllPoints()
            if b > 0 then
                icn.border:SetPoint("TOPLEFT", -b, b); icn.border:SetPoint("BOTTOMRIGHT", b, -b)
                icn.border:SetBackdrop({ edgeFile = MP.BLANK, edgeSize = b })
                local col = (a.colorByType and idx < 3) and DEBUFF[idx] or { 0, 0, 0 }
                icn.border:SetBackdropBorderColor(col[1], col[2], col[3], 1)
            else
                icn.border:SetBackdrop(nil)
            end
            for _, p in ipairs({ { icn.timer, a.timer }, { icn.stack, a.stacks } }) do
                MP:SetFont(p[1], p[2])
                p[1]:ClearAllPoints(); p[1]:SetPoint(p[2].point, icn, p[2].relPoint, p[2].x, p[2].y)
                if p[2].enabled then p[1]:Show() else p[1]:Hide() end
            end
            icn.timer:SetText(TIMES[idx]); icn.timer:SetTextColor(unpack(a.timer.color))
            icn.stack:SetText(i == 1 and "2" or ""); icn.stack:SetTextColor(unpack(a.stacks.color))
            icn:Show()
        else
            icn:Hide()
        end
    end

    -- escala e centralização no palco
    local nameTop = (u.name.enabled and (u.name.size + 4 + max(0, u.name.y)) or 0)
    local auraTop = (a.enabled and not only and #list > 0) and (a.y + a.size + 2) or 0
    local top, bot
    if only then top, bot = u.name.size, u.name.size
    else
        top = h.height / 2 + max(nameTop, auraTop)
        bot = h.height / 2 + (showCast and max(0, cb.spacing + cb.height - cb.y) or 0)
    end
    local needW = max(h.width, showCast and cw or 0) + (showCast and ic.enabled and (ic.size * 2 + 12) or 0)
    local sc = min(1, 320 / max(needW, 60), 180 / max(top + bot, 20))
    m:SetScale(sc)
    m:ClearAllPoints()
    m:SetPoint("CENTER", pv.stage, "CENTER", 0, ((bot - top) / 2) * sc / sc)
end

function MP:RefreshPreview() Refresh() end

function MP:SetPreview(on)
    if on then
        if not pv then Build() end
        pv:ClearAllPoints()
        pv:SetPoint("TOPLEFT", MonetPlatesOptions, "TOPRIGHT", 6, 0)
        pv:Show()
        Refresh()
    elseif pv then
        pv:Hide()
    end
end

-- esconde o preview quando a janela fecha
function MP:PreviewFollow(shown)
    if shown and self.db.general.preview then self:SetPreview(true)
    elseif pv then pv:Hide() end
end
