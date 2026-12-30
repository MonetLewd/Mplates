local MP = _G.MonetPlates
local plates = MP.plates
local max = math.max
local unpack, ipairs = unpack, ipairs

local hidden = CreateFrame("Frame")
hidden:Hide()
MP.hidden = hidden

local ARROWS = { ANGLE = { ">", "<" }, DOUBLE = { ">>", "<<" }, BRACKET = { "[", "]" }, DASH = { "-", "-" }, OUT = { "<", ">" } }
MP.ARROWS = ARROWS

------------------------------------------------------------------------
-- Helpers (também usados pelo preview)
------------------------------------------------------------------------
local function ApplyBorder(frame, anchor, name, size, color)
    frame:ClearAllPoints()
    if size <= 0 then frame:SetBackdrop(nil) return end
    frame:SetPoint("TOPLEFT", anchor, "TOPLEFT", -size, size)
    frame:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", size, -size)
    frame:SetBackdrop({ edgeFile = MP:Fetch("border", name), edgeSize = size })
    frame:SetBackdropBorderColor(unpack(color))
end

local function PlaceText(fs, cfg, anchor)
    MP:SetFont(fs, cfg)
    fs:ClearAllPoints()
    fs:SetPoint(cfg.point, anchor, cfg.relPoint, cfg.x, cfg.y)
    local j = "CENTER"
    if cfg.point:find("LEFT") then j = "LEFT" elseif cfg.point:find("RIGHT") then j = "RIGHT" end
    fs:SetJustifyH(j)
    if cfg.enabled then fs:Show() else fs:Hide() end
end

local function PlaceIcon(tex, cfg, anchor)
    tex:ClearAllPoints()
    tex:SetWidth(cfg.size); tex:SetHeight(cfg.size)
    tex:SetPoint(cfg.point, anchor, cfg.relPoint, cfg.x, cfg.y)
end
MP.ApplyBorder, MP.PlaceText, MP.PlaceIcon = ApplyBorder, PlaceText, PlaceIcon

-- Esconde de verdade os elementos nativos (textos, bordas, brilho)
local function SetBlizz(d, vis)
    local a = vis and 1 or 0
    d.hb:SetAlpha(a); d.cb:SetAlpha(a)
    local parent = vis and d.plate or hidden
    for _, r in ipairs(d.hide) do
        r:SetAlpha(a)
        pcall(r.SetParent, r, parent)
    end
    if vis then
        d.f:Hide(); d.clampOn = false
        d.plate:SetClampedToScreen(false); d.plate:SetClampRectInsets(0, 0, 0, 0)
    end
end

------------------------------------------------------------------------
-- Criação da UI de cada plate
------------------------------------------------------------------------
-- Estilos do ícone de elite/chefe (ícones do jogo)
local RAIDTEX = [[Interface\TargetingFrame\UI-RaidTargetingIcons]]
local function RC(c, r) return { RAIDTEX, c * 0.25, c * 0.25 + 0.25, r * 0.25, r * 0.25 + 0.25 } end
local ELITE_STYLES = {
    GOLD = { MP.path .. "Media\\Elite\\StarGold.tga", 0, 1, 0, 1 },
    SILVER = { MP.path .. "Media\\Elite\\StarSilver.tga", 0, 1, 0, 1 },
    WINGS = { MP.path .. "Media\\Elite\\StarWings.tga", 0, 1, 0, 1 },
    NATIVE = { [[Interface\Tooltips\EliteNameplateIcon]], 0, 1, 0, 1 },
    BOSSSKULL = { [[Interface\TargetingFrame\UI-TargetingFrame-Skull]], 0, 1, 0, 1 },
    STAR = RC(0, 0), CIRCLE = RC(1, 0), DIAMOND = RC(2, 0), TRIANGLE = RC(3, 0),
    MOON = RC(0, 1), SQUARE = RC(1, 1), CROSS = RC(2, 1), SKULL = RC(3, 1),
}
function MP.SetEliteStyle(tex, style)
    local s = ELITE_STYLES[style] or ELITE_STYLES.GOLD
    tex:SetTexture(s[1]); tex:SetTexCoord(s[2], s[3], s[4], s[5])
end

local plateCount = 0

-- Níveis: nomes (modo só nome) < barras < alvo. Cada plate usa uma faixa de 12 níveis.
function MP.SetLevel(d, base)
    if d.lvBase == base then return end
    d.lvBase = base
    d.f:SetFrameLevel(base)
    d.sb:SetFrameLevel(base + 1)
    d.glow:SetFrameLevel(base + 3)
    d.border:SetFrameLevel(base + 3)
    d.top:SetFrameLevel(base + 6)
    local c = d.c
    c:SetFrameLevel(base + 1); c.sb:SetFrameLevel(base + 2)
    c.border:SetFrameLevel(base + 4); c.iborder:SetFrameLevel(base + 4); c.top:SetFrameLevel(base + 6)
    local a = d.aura
    if a then
        a:SetFrameLevel(base + 5)
        for _, ic in ipairs(a.icons) do
            ic:SetFrameLevel(base + 6); ic.border:SetFrameLevel(base + 9); ic.top:SetFrameLevel(base + 11)
        end
    end
end

local function CreateUI(plate)
    plateCount = plateCount + 1
    local hb, cb = plate:GetChildren()
    -- ordem das regions no 3.3.5: ameaça, borda da vida, borda do cast, escudo, ícone, highlight, nome, nível, chefe, raid, elite
    local threat, hpBorder, castBorder, shield, castIcon, overlay, oname, olevel, boss, raid, elite = plate:GetRegions()
    local d = {
        plate = plate, hb = hb, cb = cb, threat = threat, shield = shield, cicon = castIcon,
        over = overlay, oname = oname, olevel = olevel, oboss = boss, oraid = raid, oelite = elite,
        hide = { threat, hpBorder, shield, castBorder, castIcon, overlay, oname, olevel, boss, raid, elite },
        cur = 0, target = 0, auraT = 0, posDirty = true, id = plateCount,
        defW = plate:GetWidth(), defH = plate:GetHeight(),
        hh = 7, nameTop = 0, auraTop = 0, topExt = 10, botExt = 10, halfW = 70, boxW = 140,
    }

    -- parent = UIParent: independe do alpha/escala (distância) da plate nativa
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:Hide()
    local lvl = f:GetFrameLevel()
    d.f = f
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()

    d.sb = CreateFrame("StatusBar", nil, f)
    d.sb:SetAllPoints()
    d.sb:SetFrameLevel(lvl + 1)
    d.sb:SetMinMaxValues(0, 1); d.sb:SetValue(1)
    d.hover = d.sb:CreateTexture(nil, "OVERLAY")
    d.hover:SetAllPoints(); d.hover:SetBlendMode("ADD"); d.hover:Hide()

    d.glow = CreateFrame("Frame", nil, f)
    d.glow:SetFrameLevel(lvl + 3); d.glow:Hide()
    d.border = CreateFrame("Frame", nil, f)
    d.border:SetFrameLevel(lvl + 3)

    d.top = CreateFrame("Frame", nil, f)
    d.top:SetFrameLevel(lvl + 6)
    d.name = d.top:CreateFontString(nil, "OVERLAY"); d.name:SetFont(STANDARD_TEXT_FONT, 11)
    d.level = d.top:CreateFontString(nil, "OVERLAY"); d.level:SetFont(STANDARD_TEXT_FONT, 10)
    d.hp = d.top:CreateFontString(nil, "OVERLAY"); d.hp:SetFont(STANDARD_TEXT_FONT, 9)
    d.arL = d.top:CreateFontString(nil, "OVERLAY"); d.arL:SetFont(STANDARD_TEXT_FONT, 14); d.arL:Hide()
    d.arR = d.top:CreateFontString(nil, "OVERLAY"); d.arR:SetFont(STANDARD_TEXT_FONT, 14); d.arR:Hide()

    d.raid = d.top:CreateTexture(nil, "OVERLAY")
    d.raid:SetTexture([[Interface\TargetingFrame\UI-RaidTargetingIcons]]); d.raid:Hide()
    d.elite = d.top:CreateTexture(nil, "OVERLAY")
    d.elite:SetTexture([[Interface\Tooltips\EliteNameplateIcon]]); d.elite:Hide()
    d.boss = d.top:CreateTexture(nil, "OVERLAY")
    d.boss:SetTexture([[Interface\TargetingFrame\UI-TargetingFrame-Skull]]); d.boss:Hide()

    -- cast bar
    local c = CreateFrame("Frame", nil, f)
    c:SetFrameLevel(lvl + 1); c:Hide()
    d.c = c
    c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints()
    c.sb = CreateFrame("StatusBar", nil, c); c.sb:SetAllPoints()
    c.sb:SetFrameLevel(lvl + 2)
    c.sb:SetMinMaxValues(0, 1); c.sb:SetValue(0)
    c.border = CreateFrame("Frame", nil, c); c.border:SetFrameLevel(lvl + 4)
    c.ibg = c:CreateTexture(nil, "BACKGROUND")
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c.iborder = CreateFrame("Frame", nil, c); c.iborder:SetFrameLevel(lvl + 4)
    c.top = CreateFrame("Frame", nil, c); c.top:SetFrameLevel(lvl + 6)
    c.spell = c.top:CreateFontString(nil, "OVERLAY"); c.spell:SetFont(STANDARD_TEXT_FONT, 9)
    c.time = c.top:CreateFontString(nil, "OVERLAY"); c.time:SetFont(STANDARD_TEXT_FONT, 9)

    plate:HookScript("OnShow", function()
        d.cur = 0; d.ay = nil; d.posDirty = true
        d.learned = nil; d.clampOn = false; d.kl = nil
        plate:SetClampedToScreen(false); plate:SetClampRectInsets(0, 0, 0, 0)
        if MP.ApplyHitbox then MP.ApplyHitbox(d) end
        d.casting = false; d.c:Hide()
        d.nm = nil; d.lv = nil; d.rc = nil; d.th = nil; d.v = nil; d.mx = nil; d.mn = nil
        d.guid = nil; d.sc = nil; d.alpha = nil; d.isTarget = nil; d.hovered = nil; d.ukey = nil
        d.textDirty = true; d.colorDirty = true; d.hpDirty = true
    end)
    plate:HookScript("OnHide", function()
        d.f:Hide(); d.casting = false
    end)

    return d
end

------------------------------------------------------------------------
-- Layout (aplica TODAS as opções do tipo da plate; chamado ao vivo)
------------------------------------------------------------------------
function MP.ApplyLook(d)
    local db = MP.db
    local tcfg = db.highlight.target
    if d.only then
        d.glow:Hide(); d.border:Hide()
    else
        local useGlow = d.isTarget and tcfg.enabled
        if useGlow then d.glow:Show(); d.border:Hide() else d.glow:Hide(); d.border:Show() end
    end
    if d.isTarget and tcfg.arrows.enabled then d.arL:Show(); d.arR:Show() else d.arL:Hide(); d.arR:Hide() end
    if d.hovered and not d.only and db.highlight.mouseover.enabled then d.hover:Show() else d.hover:Hide() end
end

function MP:LayoutPlate(d)
    local db = self.db
    local g = db.general
    local ukey = d.ukey or "enemyNPC"
    local u = db.units[ukey]
    local h, cb = u.health, u.castbar
    local only = u.nameOnly and true or false
    local f = d.f
    d.layKey = ukey; d.only = only

    SetBlizz(d, not g.enabled)

    f:SetWidth(h.width); f:SetHeight(h.height)
    d.sb:SetStatusBarTexture(self:Fetch("statusbar", h.texture))
    f.bg:SetTexture(self:Fetch("statusbar", h.bgTexture))
    f.bg:SetVertexColor(unpack(h.bgColor))
    ApplyBorder(d.border, f, h.border, h.borderSize, h.borderColor)
    if only then d.sb:Hide(); f.bg:Hide() else d.sb:Show(); f.bg:Show() end

    local t = db.highlight.target
    ApplyBorder(d.glow, f, "MonetPlates Pixel", t.size, t.color)

    d.hover:SetTexture(self:Fetch("statusbar", h.texture))
    d.hover:SetVertexColor(unpack(db.highlight.mouseover.color))

    -- cast bar
    local c = d.c
    c:ClearAllPoints()
    c:SetPoint("TOP", f, "BOTTOM", cb.x, -cb.spacing + cb.y)
    c:SetWidth(cb.width > 0 and cb.width or h.width); c:SetHeight(cb.height)
    c.sb:SetStatusBarTexture(self:Fetch("statusbar", cb.texture))
    c.bg:SetTexture(self:Fetch("statusbar", cb.bgTexture))
    c.bg:SetVertexColor(unpack(cb.bgColor))
    ApplyBorder(c.border, c, cb.border, cb.borderSize, cb.borderColor)

    local ic = cb.icon
    c.icon:ClearAllPoints(); c.ibg:ClearAllPoints()
    if ic.enabled then
        c.icon:SetWidth(ic.size); c.icon:SetHeight(ic.size)
        local gap = ic.gap + cb.borderSize
        if ic.position == "RIGHT" then
            c.icon:SetPoint("BOTTOMLEFT", c, "BOTTOMRIGHT", gap + ic.x, ic.y)
        else
            c.icon:SetPoint("BOTTOMRIGHT", c, "BOTTOMLEFT", -gap + ic.x, ic.y)
        end
        c.ibg:SetAllPoints(c.icon)
        c.ibg:SetTexture(self:Fetch("statusbar", cb.bgTexture))
        c.ibg:SetVertexColor(unpack(cb.bgColor))
        c.icon:Show(); c.ibg:Show()
        ApplyBorder(c.iborder, c.icon, cb.border, cb.borderSize, cb.borderColor)
    else
        c.icon:Hide(); c.ibg:Hide(); c.iborder:SetBackdrop(nil)
    end
    PlaceText(c.spell, cb.spell, c)
    PlaceText(c.time, cb.timer, c)
    if not cb.enabled or only then c:Hide(); d.casting = false end

    -- textos e ícones (no modo "só nome" tudo some, menos o nome centralizado)
    local ncfg = u.name
    if only then ncfg = setmetatable({ point = "CENTER", relPoint = "CENTER", x = 0, y = 0 }, { __index = u.name }) end
    PlaceText(d.name, ncfg, f)
    PlaceText(d.level, u.level, f)
    PlaceText(d.hp, u.hptext, f)
    PlaceIcon(d.raid, u.raid, f)
    PlaceIcon(d.elite, u.elite, f)
    PlaceIcon(d.boss, u.elite, f)
    MP.SetEliteStyle(d.elite, u.elite.style); MP.SetEliteStyle(d.boss, u.elite.bossStyle)
    if only then d.level:Hide(); d.hp:Hide(); d.elite:Hide(); d.boss:Hide() end

    -- setas do alvo
    local a = t.arrows
    local st = ARROWS[a.style] or ARROWS.ANGLE
    d.arL:SetText(st[1]); d.arR:SetText(st[2])
    local acfg = { font = g.font, size = a.size, outline = "OUTLINE", shadow = false }
    self:SetFont(d.arL, acfg); self:SetFont(d.arR, acfg)
    d.arL:SetTextColor(unpack(a.color)); d.arR:SetTextColor(unpack(a.color))
    d.arL:ClearAllPoints(); d.arR:ClearAllPoints()
    if a.attach == "NAME" and u.name.enabled then
        d.arL:SetPoint("RIGHT", d.name, "LEFT", -a.offset, 0)
        d.arR:SetPoint("LEFT", d.name, "RIGHT", a.offset, 0)
    else
        d.arL:SetPoint("RIGHT", f, "LEFT", -a.offset, 0)
        d.arR:SetPoint("LEFT", f, "RIGHT", a.offset, 0)
    end

    if self.LayoutAuras then self:LayoutAuras(d) end

    -- extensões da caixa (stacking e clamp)
    if only then
        d.hh, d.nameTop, d.auraTop = u.name.size / 2 + 2, 0, 0
        d.topExt, d.botExt, d.halfW, d.boxW = d.hh, d.hh, 60, 100
    else
        local nameTop = 0
        if u.name.enabled then nameTop = u.name.size + 4 + max(0, u.name.y) end
        if u.level.enabled then nameTop = max(nameTop, u.level.size + 4 + max(0, u.level.y)) end
        local auraTop = u.auras.enabled and (u.auras.y + u.auras.size + 2) or 0
        d.hh, d.nameTop, d.auraTop = h.height / 2, nameTop, auraTop
        d.topExt = h.height / 2 + max(nameTop, auraTop)
        d.botExt = h.height / 2 + (cb.enabled and max(0, cb.spacing + cb.height - cb.y) or 0)
        local icw = (cb.enabled and ic.enabled) and (ic.size + ic.gap + 2) or 0
        d.halfW = max(h.width, cb.width) / 2 + icw
        d.boxW = h.width
    end
    if self.ApplyHitbox then self.ApplyHitbox(d) end

    -- força reavaliação de tudo
    d.sc = nil; d.alpha = nil; d.mn = nil; d.mx = nil; d.v = nil
    d.cstate = nil; d.cmn = nil; d.cmx = nil; d.ctex = nil; d.spellName = nil
    d.textDirty = true; d.colorDirty = true; d.hpDirty = true
    d.auraT = 0; d.posDirty = true; d.ay = nil
    MP.ApplyLook(d)
end

function MP:RefreshAll()
    if not self.db then return end
    if self.ApplyWorld then self:ApplyWorld() end
    for _, d in pairs(plates) do self:LayoutPlate(d) end
    if self.RefreshPreview then self:RefreshPreview() end
end

MP.CreateUI = CreateUI
