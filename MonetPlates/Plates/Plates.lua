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
-- Ícones de elite/chefe: estrela desenhada por código (sem arquivos de imagem) ou ícones do jogo
local RAIDTEX = [[Interface\TargetingFrame\UI-RaidTargetingIcons]]
local function RC(c, r) return { RAIDTEX, c * 0.25, c * 0.25 + 0.25, r * 0.25, r * 0.25 + 0.25 } end
local ELITE_STYLES = {
    NATIVE = { [[Interface\Tooltips\EliteNameplateIcon]], 0, 1, 0, 1 },
    BOSSSKULL = { [[Interface\TargetingFrame\UI-TargetingFrame-Skull]], 0, 1, 0, 1 },
    STAR = RC(0, 0), CIRCLE = RC(1, 0), DIAMOND = RC(2, 0), TRIANGLE = RC(3, 0),
    MOON = RC(0, 1), SQUARE = RC(1, 1), CROSS = RC(2, 1), SKULL = RC(3, 1),
}
local CODE_STARS = {
    GOLD = { { 1, 0.93, 0.47 }, { 0.87, 0.59, 0.08 } },
    SILVER = { { 0.96, 0.96, 0.98 }, { 0.59, 0.61, 0.67 } },
}

-- Geometria da estrela: cortes horizontais do polígono (calculado uma vez)
local ROWS, OUTSCALE = 14, 1.3
local segs
local function StarPoly(scale)
    local pts = {}
    for i = 0, 9 do
        local ang = math.rad(-90 + i * 36)
        local r = (i % 2 == 0 and 1 or 0.382) * scale
        pts[#pts + 1] = { r * math.cos(ang), r * math.sin(ang) }
    end
    return pts
end
local function Slice(poly, y)
    local xs = {}
    local n = #poly
    for i = 1, n do
        local a, b = poly[i], poly[i % n + 1]
        if (a[2] <= y and b[2] > y) or (b[2] <= y and a[2] > y) then
            xs[#xs + 1] = a[1] + (y - a[2]) / (b[2] - a[2]) * (b[1] - a[1])
        end
    end
    table.sort(xs)
    return xs
end
local function BuildSegs()
    segs = {}
    local out, fill = StarPoly(OUTSCALE), StarPoly(1)
    local x0, x1, y0, y1 = -0.951 * OUTSCALE, 0.951 * OUTSCALE, -OUTSCALE, 0.809 * OUTSCALE
    local w, h = x1 - x0, y1 - y0
    for r = 1, ROWS do
        local v0, v1 = (r - 1) / ROWS, r / ROWS
        local y = y0 + (v0 + v1) / 2 * h
        for layer = 1, 2 do
            local xs = Slice(layer == 1 and out or fill, y)
            for k = 1, #xs - 1, 2 do
                segs[#segs + 1] = { layer = layer, v0 = v0, v1 = v1, u0 = (xs[k] - x0) / w, u1 = (xs[k + 1] - x0) / w, t = (r - 0.5) / ROWS }
            end
        end
    end
end

local function LayoutStar(f)
    local w, h = f:GetWidth(), f:GetHeight()
    if not f.shapes then return end
    for i, s in ipairs(f.segs) do
        local tx = f.shapes[i]
        tx:ClearAllPoints()
        tx:SetPoint("TOPLEFT", f, "TOPLEFT", s.u0 * w, -s.v0 * h)
        tx:SetWidth(max(0.5, (s.u1 - s.u0) * w)); tx:SetHeight((s.v1 - s.v0) * h + 0.4)
    end
end

-- Cria um "ícone" (frame com textura e, quando necessário, a estrela desenhada)
function MP.NewIcon(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(14); f:SetHeight(14)
    f.tex = f:CreateTexture(nil, "OVERLAY"); f.tex:SetAllPoints()
    f:SetScript("OnSizeChanged", LayoutStar)
    f:Hide()
    return f
end

function MP.SetEliteStyle(f, style)
    if not CODE_STARS[style] and not ELITE_STYLES[style] then style = "GOLD" end
    if f.style == style then return end
    f.style = style
    local code = CODE_STARS[style]
    if code then
        if not segs then BuildSegs() end
        f.tex:Hide()
        if not f.shapes then
            f.shapes, f.segs = {}, segs
            for i, s in ipairs(segs) do
                local tx = f:CreateTexture(nil, s.layer == 1 and "BORDER" or "ARTWORK")
                tx:SetTexture(MP.BLANK)
                f.shapes[i] = tx
            end
            LayoutStar(f)
        end
        for i, s in ipairs(segs) do
            local tx = f.shapes[i]
            if s.layer == 1 then tx:SetVertexColor(0.06, 0.04, 0.02, 1)
            else
                local c1, c2 = code[1], code[2]
                tx:SetVertexColor(c1[1] + (c2[1] - c1[1]) * s.t, c1[2] + (c2[2] - c1[2]) * s.t, c1[3] + (c2[3] - c1[3]) * s.t, 1)
            end
            tx:Show()
        end
    else
        if f.shapes then for _, tx in ipairs(f.shapes) do tx:Hide() end end
        local s = ELITE_STYLES[style] or ELITE_STYLES.STAR
        f.tex:SetTexture(s[1]); f.tex:SetTexCoord(s[2], s[3], s[4], s[5]); f.tex:Show()
    end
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

-- Strata: auras fora do alvo (BACKGROUND) < plates (LOW) < auras do alvo (MEDIUM) < config (HIGH)
function MP.SetAuraStrata(d, strata)
    local a = d.aura
    if not a or d.auraStrata == strata then return end
    d.auraStrata = strata
    a:SetFrameStrata(strata)
    for _, ic in ipairs(a.icons) do
        ic:SetFrameStrata(strata); ic.border:SetFrameStrata(strata); ic.top:SetFrameStrata(strata)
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
    f:SetFrameStrata("LOW")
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
    d.elite = MP.NewIcon(d.top)
    d.boss = MP.NewIcon(d.top)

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
        d.cur = 0; d.ay = nil; d.posDirty = true; d.force = true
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
    MP.SetEliteStyle(d.elite, u.elite.style); MP.SetEliteStyle(d.boss, "BOSSSKULL")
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
