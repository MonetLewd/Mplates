local MP = _G.MonetPlates
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local FLAT = [[Interface\Buttons\WHITE8X8]]

------------------------------------------------------------------------
-- Acesso por caminho
------------------------------------------------------------------------
local function Resolve(path)
    local keys = {}
    for k in path:gmatch("[^%.]+") do keys[#keys + 1] = k end
    local t = MP.db
    for i = 1, #keys - 1 do t = t[keys[i]] end
    return t, keys[#keys]
end
local function Get(path) local t, k = Resolve(path); return t[k] end
local function Set(path, v) local t, k = Resolve(path); t[k] = v; MP:RefreshAll() end
MP.Get, MP.Set = Get, Set

local function L(s) return MP:L(s) end

------------------------------------------------------------------------
-- Tema (cor de destaque = classe do jogador)
------------------------------------------------------------------------
local THEME = {
    bg = { 0.055, 0.058, 0.075, 0.98 }, panel = { 0.085, 0.09, 0.115, 1 },
    card = { 0.125, 0.13, 0.165, 1 }, hover = { 0.17, 0.18, 0.23, 1 },
    border = { 0.22, 0.23, 0.29, 1 }, text = { 0.93, 0.94, 0.97, 1 }, muted = { 0.6, 0.62, 0.7, 1 },
    track = { 0.03, 0.03, 0.04, 1 },
    accent = { 1, 0.82, 0.2, 1 }, accentDim = { 1, 0.82, 0.2, 0.2 },
}
MP.THEME = THEME

function MP:InitTheme()
    local _, class = UnitClass("player")
    local cc = class and RAID_CLASS_COLORS[class]
    if cc then
        THEME.accent = { cc.r, cc.g, cc.b, 1 }
        THEME.accentDim = { cc.r, cc.g, cc.b, 0.22 }
    end
end

local function Paint(f, bg, border, edge)
    f:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = edge or 1 })
    f:SetBackdropColor(unpack(bg)); f:SetBackdropBorderColor(unpack(border))
end
local function Font(fs, size, outline)
    if not fs:SetFont(MP:Fetch("font", "Expressway"), size, outline) then fs:SetFont(STANDARD_TEXT_FONT, size, outline) end
end
local function FS(parent, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    Font(fs, size)
    fs:SetTextColor(unpack(color or THEME.text))
    return fs
end
MP.Paint, MP.UIFont, MP.UIFS = Paint, Font, FS

local function Btn(parent, x, y, w, h, text, func, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h); b:SetPoint("TOPLEFT", x, y)
    local bg, bd = THEME.card, THEME.border
    if primary then bg, bd = THEME.accentDim, THEME.accent end
    Paint(b, bg, bd)
    b.text = FS(b, 12, primary and THEME.accent or THEME.text); b.text:SetPoint("CENTER"); b.text:SetText(text)
    b:SetScript("OnEnter", function(s) Paint(s, THEME.hover, THEME.accent) end)
    b:SetScript("OnLeave", function(s) Paint(s, bg, bd) end)
    b:SetScript("OnClick", func)
    return b
end
MP.UIBtn = Btn

------------------------------------------------------------------------
-- Menu suspenso próprio
------------------------------------------------------------------------
local catcher = CreateFrame("Button", nil, UIParent)
catcher:SetAllPoints(UIParent); catcher:SetFrameStrata("FULLSCREEN_DIALOG"); catcher:Hide()
local menu = CreateFrame("Frame", nil, UIParent)
menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetFrameLevel(catcher:GetFrameLevel() + 2); menu:Hide()
catcher:SetScript("OnClick", function() menu:Hide(); catcher:Hide() end)
local mbtns = {}

function MP:OpenMenu(anchor, values, current, onSelect)
    Paint(menu, { 0.07, 0.075, 0.1, 0.99 }, THEME.accent)
    for i, e in ipairs(values) do
        local b = mbtns[i]
        if not b then
            b = CreateFrame("Button", nil, menu)
            b:SetHeight(22)
            b:SetPoint("TOPLEFT", 3, -3 - (i - 1) * 22); b:SetPoint("TOPRIGHT", -3, -3 - (i - 1) * 22)
            b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetAllPoints(); b.sel:SetTexture(1, 1, 1, 0.08)
            b:SetHighlightTexture(FLAT, "ADD"); b:GetHighlightTexture():SetAlpha(0.12)
            b.text = FS(b, 12); b.text:SetPoint("LEFT", 8, 0)
            mbtns[i] = b
        end
        b.text:SetText(L(e[2] or e[1]))
        if e[1] == current then b.sel:Show(); b.text:SetTextColor(unpack(THEME.accent))
        else b.sel:Hide(); b.text:SetTextColor(unpack(THEME.text)) end
        b:SetScript("OnClick", function() menu:Hide(); catcher:Hide(); onSelect(e[1]) end)
        b:Show()
    end
    for i = #values + 1, #mbtns do mbtns[i]:Hide() end
    local h = #values * 22 + 6
    menu:SetWidth(anchor:GetWidth()); menu:SetHeight(h)
    menu:ClearAllPoints()
    if (anchor:GetBottom() or 0) < h + 10 then menu:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2)
    else menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2) end
    catcher:Show(); menu:Show()
end

------------------------------------------------------------------------
-- Seletor de mídia (SharedMedia): mostra o item atual e prévia de fonte/textura/borda
------------------------------------------------------------------------
local ROWS, RH = 12, 26
local picker = CreateFrame("Frame", "MonetPlatesPicker", UIParent)
picker:SetWidth(320); picker:SetHeight(RH * ROWS + 96)
picker:SetFrameStrata("FULLSCREEN_DIALOG")
picker:EnableMouse(true); picker:EnableMouseWheel(true); picker:Hide()
table.insert(UISpecialFrames, "MonetPlatesPicker")
local pTitle, pFilter, pScroll
local pState = { list = {}, mtype = nil, current = nil, cb = nil }
local prow = {}

local function UpdatePicker()
    local list = pState.list
    FauxScrollFrame_Update(pScroll, #list, ROWS, RH)
    local off = FauxScrollFrame_GetOffset(pScroll)
    for i = 1, ROWS do
        local row, name = prow[i], list[off + i]
        if name then
            row.name = name
            row.text:SetText(name)
            if pState.mtype == "font" then
                if not row.text:SetFont(MP:Fetch("font", name), 13) then Font(row.text, 12) end
            else
                Font(row.text, 12)
            end
            if pState.mtype == "statusbar" then
                row.bar:SetTexture(MP:Fetch("statusbar", name)); row.bar:Show()
            else row.bar:Hide() end
            if pState.mtype == "border" then
                local path = MP:Fetch("border", name)
                local edge = (path == MP.BLANK) and 1 or 6
                row.pv:SetBackdrop({ edgeFile = path, edgeSize = edge })
                row.pv:SetBackdropBorderColor(1, 1, 1, 1)
                row.pv:Show()
            else row.pv:Hide() end
            if name == pState.current then row.sel:Show(); row.text:SetTextColor(unpack(THEME.accent))
            else row.sel:Hide(); row.text:SetTextColor(unpack(THEME.text)) end
            row:Show()
        else
            row:Hide()
        end
    end
end

local function BuildList()
    local q = (pFilter:GetText() or ""):lower()
    local out = {}
    for _, n in ipairs(MP:List(pState.mtype)) do
        if q == "" or n:lower():find(q, 1, true) then out[#out + 1] = n end
    end
    pState.list = out
    UpdatePicker()
end

local pBuilt
local function BuildPicker()
    if pBuilt then return end
    pBuilt = true
    Paint(picker, THEME.bg, THEME.accent)
    pTitle = FS(picker, 14, THEME.accent); pTitle:SetPoint("TOPLEFT", 14, -14)
    pFilter = CreateFrame("EditBox", nil, picker)
    pFilter:SetWidth(260); pFilter:SetHeight(24); pFilter:SetPoint("TOPLEFT", 14, -40)
    Paint(pFilter, THEME.card, THEME.border)
    Font(pFilter, 12); pFilter:SetTextColor(unpack(THEME.text)); pFilter:SetTextInsets(8, 8, 0, 0)
    pFilter:SetAutoFocus(false)
    pFilter:SetScript("OnTextChanged", BuildList)
    pFilter:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    pScroll = CreateFrame("ScrollFrame", "MonetPlatesPickerScroll", picker, "FauxScrollFrameTemplate")
    pScroll:SetPoint("TOPLEFT", 10, -72); pScroll:SetPoint("BOTTOMRIGHT", -30, 12)
    pScroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, RH, UpdatePicker)
    end)
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, picker)
        row:SetWidth(272); row:SetHeight(RH)
        row:SetPoint("TOPLEFT", 14, -72 - (i - 1) * RH)
        row.bar = row:CreateTexture(nil, "BACKGROUND")
        row.bar:SetPoint("TOPLEFT", 0, -3); row.bar:SetPoint("BOTTOMRIGHT", 0, 3)
        row.bar:SetVertexColor(0.2, 0.22, 0.3, 1)
        row.sel = row:CreateTexture(nil, "BORDER"); row.sel:SetAllPoints(); row.sel:SetTexture(unpack(THEME.accentDim))
        row:SetHighlightTexture(FLAT, "ADD"); row:GetHighlightTexture():SetAlpha(0.1)
        row.pv = CreateFrame("Frame", nil, row)
        row.pv:SetWidth(64); row.pv:SetHeight(20); row.pv:SetPoint("RIGHT", -6, 0); row.pv:Hide()
        row.text = FS(row, 12); row.text:SetPoint("LEFT", 8, 0)
        row:SetScript("OnClick", function(self)
            if pState.cb then pState.cb(self.name) end
            picker:Hide()
        end)
        prow[i] = row
    end
    picker:SetScript("OnMouseWheel", function(_, delta)
        local sb = _G["MonetPlatesPickerScrollScrollBar"]
        if sb then sb:SetValue(sb:GetValue() - delta * RH * 3) end
    end)
    local x = Btn(picker, 0, 0, 24, 24, "x", function() picker:Hide() end)
    x:ClearAllPoints(); x:SetPoint("TOPRIGHT", -10, -10)
end

function MP:OpenPicker(mtype, current, cb, title)
    BuildPicker()
    pState.mtype, pState.current, pState.cb = mtype, current, cb
    pTitle:SetText(title or mtype)
    pFilter:SetText("")
    picker:ClearAllPoints(); picker:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    picker:Show()
    BuildList()
end

------------------------------------------------------------------------
-- Widgets (assinatura: parent, x, y, w, o  ->  altura, widget)
------------------------------------------------------------------------
local BUILD = {}
MP.BUILD = BUILD

function BUILD.header(parent, x, y, w, o)
    local fs = FS(parent, 14, THEME.accent); fs:SetPoint("TOPLEFT", x + 2, y - 8); fs:SetText(L(o.label))
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1); line:SetPoint("TOPLEFT", x, y - 30); line:SetWidth(w)
    line:SetTexture(unpack(THEME.border))
    return 38
end

function BUILD.label(parent, x, y, w, o)
    local fs = FS(parent, 11, THEME.muted); fs:SetPoint("TOPLEFT", x + 2, y - 2)
    fs:SetWidth(w - 4); fs:SetJustifyH("LEFT"); fs:SetText(L(o.label))
    return max(20, fs:GetHeight() + 8)
end

function BUILD.check(parent, x, y, w, o)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(24); b:SetPoint("TOPLEFT", x, y - 4)
    b.box = CreateFrame("Frame", nil, b)
    b.box:SetWidth(16); b.box:SetHeight(16); b.box:SetPoint("LEFT", 2, 0)
    b.dot = b.box:CreateTexture(nil, "OVERLAY")
    b.dot:SetPoint("TOPLEFT", 3, -3); b.dot:SetPoint("BOTTOMRIGHT", -3, 3); b.dot:SetTexture(unpack(THEME.accent))
    b.lbl = FS(b, 12); b.lbl:SetPoint("LEFT", b.box, "RIGHT", 8, 0); b.lbl:SetText(L(o.label))
    b.lbl:SetWidth(w - 32); b.lbl:SetJustifyH("LEFT")
    b:SetScript("OnEnter", function(s) s.lbl:SetTextColor(unpack(THEME.accent)) end)
    b:SetScript("OnLeave", function(s) s.lbl:SetTextColor(unpack(THEME.text)) end)
    b:SetScript("OnClick", function(self)
        Set(o.path, not Get(o.path)); self:Refresh()
        if o.after then o.after() end
    end)
    b.Refresh = function(self)
        if Get(o.path) then self.dot:Show(); Paint(self.box, THEME.accentDim, THEME.accent)
        else self.dot:Hide(); Paint(self.box, THEME.card, THEME.border) end
    end
    return 30, b
end

-- Slider no estilo da referência: rótulo centralizado em cima, trilho, thumb retangular
-- e caixa com o valor entre o mínimo e o máximo
function BUILD.slider(parent, x, y, w, o)
    local step = o.step or 1
    local tw = w - 8
    local lbl = FS(parent, 12, THEME.accent); lbl:SetPoint("TOPLEFT", x, y - 2)
    lbl:SetWidth(w); lbl:SetJustifyH("CENTER"); lbl:SetText(L(o.label))

    local track = CreateFrame("Frame", nil, parent)
    track:SetWidth(tw); track:SetHeight(6); track:SetPoint("TOPLEFT", x + 4, y - 25)
    Paint(track, THEME.track, THEME.border)
    local fill = track:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1); fill:SetPoint("BOTTOMLEFT", 1, 1); fill:SetWidth(1)
    fill:SetTexture(THEME.accent[1], THEME.accent[2], THEME.accent[3], 0.55)

    local s = CreateFrame("Slider", nil, parent)
    s:SetOrientation("HORIZONTAL")
    s:SetWidth(tw); s:SetHeight(16); s:SetPoint("TOPLEFT", x + 4, y - 20)
    s:SetMinMaxValues(o.min, o.max); s:SetValueStep(step)
    s:SetThumbTexture(FLAT)
    local thumb = s:GetThumbTexture()
    thumb:SetWidth(10); thumb:SetHeight(16); thumb:SetVertexColor(unpack(THEME.accent))

    local mn = FS(parent, 10, THEME.muted); mn:SetPoint("TOPLEFT", x + 4, y - 44); mn:SetText(o.min)
    local mx = FS(parent, 10, THEME.muted); mx:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + w - 4, y - 44); mx:SetText(o.max)
    local eb = CreateFrame("EditBox", nil, parent)
    eb:SetWidth(70); eb:SetHeight(20); eb:SetPoint("TOPLEFT", x + w / 2 - 35, y - 40)
    Paint(eb, THEME.card, THEME.border)
    Font(eb, 12); eb:SetTextColor(unpack(THEME.text)); eb:SetJustifyH("CENTER"); eb:SetAutoFocus(false)
    eb:SetTextInsets(2, 2, 0, 0)

    local function show(v)
        eb:SetText(string.format("%g", v))
        local frac = (v - o.min) / (o.max - o.min)
        fill:SetWidth(max(1, frac * (tw - 2)))
    end
    s:SetScript("OnValueChanged", function(self, v)
        v = floor(v / step + 0.5) * step
        show(v)
        if self.noSet then return end
        if Get(o.path) ~= v then Set(o.path, v) end
    end)
    eb:SetScript("OnEnterPressed", function(self)
        local v = tonumber(self:GetText())
        if v then
            v = min(o.max, max(o.min, floor(v / step + 0.5) * step))
            Set(o.path, v)
        end
        s:Refresh(); self:ClearFocus()
    end)
    eb:SetScript("OnEscapePressed", function(self) s:Refresh(); self:ClearFocus() end)
    s.Refresh = function(self)
        self.noSet = true
        local v = Get(o.path)
        self:SetValue(v); show(v)
        self.noSet = false
    end
    return 66, s
end

local function SelectButton(parent, x, y, w, label)
    local lbl = FS(parent, 11, THEME.muted); lbl:SetPoint("TOPLEFT", x + 2, y - 2); lbl:SetText(L(label))
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(24); b:SetPoint("TOPLEFT", x, y - 18)
    Paint(b, THEME.card, THEME.border)
    b.val = FS(b, 12); b.val:SetPoint("LEFT", 8, 0); b.val:SetWidth(w - 30); b.val:SetJustifyH("LEFT")
    local caret = FS(b, 11, THEME.muted); caret:SetPoint("RIGHT", -8, 0); caret:SetText("v")
    b:SetScript("OnEnter", function(s) Paint(s, THEME.hover, THEME.accent) end)
    b:SetScript("OnLeave", function(s) Paint(s, THEME.card, THEME.border) end)
    return b
end

function BUILD.dd(parent, x, y, w, o)
    local b = SelectButton(parent, x, y, w, o.label)
    local function labelOf(v)
        for _, e in ipairs(o.values) do if e[1] == v then return L(e[2] or e[1]) end end
        return tostring(v)
    end
    b.Refresh = function(self) self.val:SetText(labelOf(Get(o.path))) end
    b:SetScript("OnClick", function(self)
        MP:OpenMenu(self, o.values, Get(o.path), function(v)
            Set(o.path, v); self:Refresh()
            if o.after then o.after() end
        end)
    end)
    return 50, b
end

-- Presets de posição (texto/ícone): ajusta point + relPoint e zera X/Y
local PRESETS = {
    { "TOPLEFT", "Top left", "BOTTOMLEFT", "TOPLEFT" },
    { "TOP", "Top", "BOTTOM", "TOP" },
    { "TOPRIGHT", "Top right", "BOTTOMRIGHT", "TOPRIGHT" },
    { "LEFT", "Left (outside)", "RIGHT", "LEFT" },
    { "RIGHT", "Right (outside)", "LEFT", "RIGHT" },
    { "BOTTOMLEFT", "Bottom left", "TOPLEFT", "BOTTOMLEFT" },
    { "BOTTOM", "Bottom", "TOP", "BOTTOM" },
    { "BOTTOMRIGHT", "Bottom right", "TOPRIGHT", "BOTTOMRIGHT" },
    { "CENTER", "Center", "CENTER", "CENTER" },
    { "INLEFT", "Inside left", "LEFT", "LEFT" },
    { "INRIGHT", "Inside right", "RIGHT", "RIGHT" },
}
function BUILD.preset(parent, x, y, w, o)
    local b = SelectButton(parent, x, y, w, "Position preset")
    local values = {}
    for i, p in ipairs(PRESETS) do values[i] = { p[1], p[2] } end
    local function current()
        local c = Get(o.path)
        for _, p in ipairs(PRESETS) do
            if c.point == p[3] and c.relPoint == p[4] then return p[1], p[2] end
        end
        return "CUSTOM", "Custom"
    end
    b.Refresh = function(self) local _, l = current(); self.val:SetText(L(l)) end
    b:SetScript("OnClick", function(self)
        MP:OpenMenu(self, values, (current()), function(key)
            for _, p in ipairs(PRESETS) do
                if p[1] == key then
                    local c = Get(o.path)
                    c.point, c.relPoint, c.x, c.y = p[3], p[4], 0, 0
                end
            end
            MP:RefreshAll(); MP:RefreshOptions()
        end)
    end)
    return 50, b
end

function BUILD.media(parent, x, y, w, o)
    local b = SelectButton(parent, x, y, w, o.label)
    b.Refresh = function(self) self.val:SetText(Get(o.path) or "?") end
    b:SetScript("OnClick", function(self)
        MP:OpenPicker(o.mt, Get(o.path), function(name)
            Set(o.path, name)
            if o.apply then MP:ApplyGeneralFont() end
            self:Refresh(); MP:RefreshOptions()
        end, L(o.label))
    end)
    return 50, b
end

function BUILD.color(parent, x, y, w, o)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(26); b:SetPoint("TOPLEFT", x, y - 3)
    local sw = CreateFrame("Frame", nil, b)
    sw:SetWidth(34); sw:SetHeight(20); sw:SetPoint("LEFT", 2, 0)
    Paint(sw, { 1, 1, 1, 1 }, THEME.border)
    local lbl = FS(b, 12); lbl:SetPoint("LEFT", sw, "RIGHT", 10, 0); lbl:SetText(L(o.label))
    lbl:SetWidth(w - 54); lbl:SetJustifyH("LEFT")
    b:SetScript("OnEnter", function() lbl:SetTextColor(unpack(THEME.accent)) end)
    b:SetScript("OnLeave", function() lbl:SetTextColor(unpack(THEME.text)) end)
    b.Refresh = function()
        local c = Get(o.path)
        sw:SetBackdropColor(c[1], c[2], c[3], 1)
    end
    b:SetScript("OnClick", function()
        local c = Get(o.path)
        local function apply()
            local r, g, bl = ColorPickerFrame:GetColorRGB()
            local a = c[4] or 1
            if o.alpha then a = 1 - OpacitySliderFrame:GetValue() end
            Set(o.path, { r, g, bl, a })
            c = Get(o.path); b.Refresh()
        end
        ColorPickerFrame.func = apply
        ColorPickerFrame.opacityFunc = apply
        ColorPickerFrame.hasOpacity = o.alpha and true or false
        ColorPickerFrame.opacity = 1 - (c[4] or 1)
        ColorPickerFrame.previousValues = { c[1], c[2], c[3], c[4] or 1 }
        ColorPickerFrame.cancelFunc = function(prev) Set(o.path, { prev[1], prev[2], prev[3], prev[4] }); b.Refresh() end
        ColorPickerFrame:SetColorRGB(c[1], c[2], c[3])
        ColorPickerFrame:Hide(); ColorPickerFrame:Show()
    end)
    return 32, b
end

function BUILD.button(parent, x, y, w, o)
    Btn(parent, x, y - 4, w, 28, L(o.label), function() o.func(); MP:RefreshOptions() end, true)
    return 38
end

function BUILD.reset(parent, x, y, w, o)
    Btn(parent, x, y - 4, w, 28, L(o.label or "Restore defaults"), function()
        for _, sec in ipairs(o.sections) do MP:ResetSection(sec) end
        MP:RefreshOptions()
    end, false)
    return 38
end

function BUILD.blacklist(parent, x, y, w, o)
    local base = o.path
    local ROWH, VIS = 24, 6
    local lbl = FS(parent, 11, THEME.muted); lbl:SetPoint("TOPLEFT", x + 2, y - 2); lbl:SetText(L("Spell name or ID"))
    local eb = CreateFrame("EditBox", nil, parent)
    eb:SetWidth(w - 96); eb:SetHeight(24); eb:SetPoint("TOPLEFT", x, y - 18)
    Paint(eb, THEME.card, THEME.border)
    Font(eb, 12); eb:SetTextColor(unpack(THEME.text)); eb:SetTextInsets(8, 8, 0, 0); eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    local holder = {}
    local function bl() return Get(base) end

    -- lista com ícone, nome e botão de remover
    local box = CreateFrame("Frame", nil, parent)
    box:SetWidth(w); box:SetHeight(ROWH * VIS + 4); box:SetPoint("TOPLEFT", x, y - 50)
    Paint(box, THEME.card, THEME.border)
    local sf = CreateFrame("ScrollFrame", nil, box)
    sf:SetPoint("TOPLEFT", 2, -2); sf:SetPoint("BOTTOMRIGHT", -2, 2)
    local content = CreateFrame("Frame", nil, sf)
    content:SetWidth(w - 4); content:SetHeight(ROWH)
    sf:SetScrollChild(content)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(s, d)
        local mx = max(0, content:GetHeight() - s:GetHeight())
        s:SetVerticalScroll(min(mx, max(0, s:GetVerticalScroll() - d * ROWH * 2)))
    end)
    local empty = FS(box, 11, THEME.muted); empty:SetPoint("CENTER"); empty:SetText(L("Blacklist empty"))
    local rows = {}

    local function describe(k)
        local name, icon
        if type(k) == "number" then
            local n, _, ic = GetSpellInfo(k)
            name, icon = n or ("ID " .. k), ic or MP.spellIcons[k]
            if n then name = n .. "  |cff888888(" .. k .. ")|r" end
        else
            local n, _, ic = GetSpellInfo(k)
            name = n or k
            icon = ic or MP.spellIcons[k]
        end
        return name, icon or [[Interface\Icons\INV_Misc_QuestionMark]]
    end

    holder.Refresh = function()
        local keys = {}
        for k in pairs(bl()) do keys[#keys + 1] = k end
        table.sort(keys, function(p, q) return tostring(p):lower() < tostring(q):lower() end)
        if #keys > 0 then empty:Hide() else empty:Show() end
        for i, k in ipairs(keys) do
            local r = rows[i]
            if not r then
                r = CreateFrame("Frame", nil, content)
                r:SetHeight(ROWH); r:SetWidth(w - 4)
                r:SetPoint("TOPLEFT", 0, -(i - 1) * ROWH)
                r.icon = r:CreateTexture(nil, "ARTWORK")
                r.icon:SetWidth(18); r.icon:SetHeight(18); r.icon:SetPoint("LEFT", 6, 0)
                r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                r.name = FS(r, 12); r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0); r.name:SetWidth(w - 70); r.name:SetJustifyH("LEFT")
                r.x = Btn(r, 0, 0, 22, 18, "x", nil, false)
                r.x:ClearAllPoints(); r.x:SetPoint("RIGHT", -6, 0)
                rows[i] = r
            end
            local name, icon = describe(k)
            r.icon:SetTexture(icon); r.name:SetText(name)
            r.x:SetScript("OnClick", function() bl()[k] = nil; holder.Refresh(); MP:RefreshAll() end)
            r:Show()
        end
        for i = #keys + 1, #rows do rows[i]:Hide() end
        content:SetHeight(max(ROWH, #keys * ROWH))
    end

    local function add()
        local t = strtrim(eb:GetText() or "")
        if t == "" then return end
        local k = tonumber(t) or t:lower()
        bl()[k] = true; eb:SetText(""); eb:ClearFocus(); holder.Refresh(); MP:RefreshAll()
    end
    eb:SetScript("OnEnterPressed", add)
    Btn(parent, x + w - 88, y - 18, 88, 24, L("Add"), add, true)
    return 50 + ROWH * VIS + 12, holder
end

------------------------------------------------------------------------
-- Perfis: aba com botões + janela própria para cada ação
------------------------------------------------------------------------
local PERR = { empty = "Enter a profile name.", exists = "A profile with that name already exists.",
    format = "Invalid string (it must start with MPv1:).", corrupt = "Corrupted or incomplete string.",
    last = "You cannot delete the only profile." }

local dlg

local function Say(text, good)
    if not dlg then return end
    local p, r = text:match("^(.-: )(.*)$")
    if p then text = L(p) .. r else text = L(text) end
    dlg.msg:SetText(text)
    dlg.msg:SetTextColor(unpack(good and THEME.accent or { 0.95, 0.4, 0.4, 1 }))
end

local function BuildDialog()
    dlg = CreateFrame("Frame", "MonetPlatesProfileDialog", UIParent)
    dlg:SetWidth(540); dlg:SetFrameStrata("FULLSCREEN_DIALOG"); dlg:SetPoint("CENTER")
    dlg:EnableMouse(true); dlg:SetMovable(true); dlg:RegisterForDrag("LeftButton")
    dlg:SetScript("OnDragStart", dlg.StartMoving); dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
    Paint(dlg, THEME.bg, THEME.accent)
    dlg:Hide()
    tinsert(UISpecialFrames, "MonetPlatesProfileDialog")

    dlg.title = FS(dlg, 15, THEME.text); dlg.title:SetPoint("TOPLEFT", 18, -14)
    dlg.nameLbl = FS(dlg, 11, THEME.muted); dlg.nameLbl:SetPoint("TOPLEFT", 20, -46)
    local nb = CreateFrame("EditBox", nil, dlg)
    nb:SetHeight(26); nb:SetPoint("TOPLEFT", 18, -62); nb:SetPoint("TOPRIGHT", -18, -62)
    Paint(nb, THEME.card, THEME.border)
    Font(nb, 12); nb:SetTextColor(unpack(THEME.text)); nb:SetTextInsets(8, 8, 0, 0); nb:SetAutoFocus(false)
    nb:SetMaxLetters(32)
    nb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    nb:SetScript("OnEnterPressed", function(s) s:ClearFocus(); if dlg.action then dlg.action() end end)
    dlg.name = nb

    dlg.areaLbl = FS(dlg, 11, THEME.muted); dlg.areaLbl:SetPoint("TOPLEFT", 20, -100)
    local sf = CreateFrame("ScrollFrame", "MonetPlatesProfileScroll", dlg, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 20, -118); sf:SetPoint("BOTTOMRIGHT", -40, 76)
    local back = CreateFrame("Frame", nil, dlg)
    back:SetPoint("TOPLEFT", sf, -4, 4); back:SetPoint("BOTTOMRIGHT", sf, 22, -4)
    back:SetFrameLevel(sf:GetFrameLevel() - 1)
    Paint(back, THEME.card, THEME.border)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetWidth(470); eb:SetHeight(150)
    eb:SetFontObject(ChatFontNormal)
    pcall(eb.SetMaxLetters, eb, 0)
    eb:SetTextColor(unpack(THEME.text)); eb:SetTextInsets(4, 4, 4, 4)
    sf:SetScrollChild(eb)
    eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    eb:SetScript("OnTextChanged", function(s)
        if ScrollingEdit_OnTextChanged then ScrollingEdit_OnTextChanged(s, s:GetParent()) end
    end)
    eb:SetScript("OnCursorChanged", function(s, ...)
        if ScrollingEdit_OnCursorChanged then ScrollingEdit_OnCursorChanged(s, ...) end
    end)
    sf:EnableMouse(true)
    sf:SetScript("OnMouseDown", function() eb:SetFocus() end)
    dlg.sf, dlg.back, dlg.text = sf, back, eb

    dlg.msg = FS(dlg, 11, THEME.muted); dlg.msg:SetPoint("BOTTOMLEFT", 20, 50); dlg.msg:SetWidth(500); dlg.msg:SetJustifyH("LEFT")
    dlg.ok = Btn(dlg, 18, -1, 130, 26, "", function() if dlg.action then dlg.action() end end, true)
    dlg.ok:ClearAllPoints(); dlg.ok:SetPoint("BOTTOMLEFT", 18, 14)
    dlg.close = Btn(dlg, 0, 0, 100, 26, L("Close"), function() dlg:Hide() end, false)
    dlg.close:ClearAllPoints(); dlg.close:SetPoint("BOTTOMRIGHT", -18, 14)
end

local function ShowText(show)
    for _, fr in ipairs({ dlg.areaLbl, dlg.sf, dlg.back }) do if show then fr:Show() else fr:Hide() end end
    dlg:SetHeight(show and 380 or 190)
end

function MP:OpenProfileDialog(mode)
    if not dlg then BuildDialog() end
    dlg.msg:SetText("")
    dlg.text:SetText("")
    local function finish(msgText)
        MP._pmsg = { msgText, true }
        dlg:Hide()
        MP:RefreshOptions()
    end
    if mode == "new" then
        ShowText(false)
        dlg.title:SetText(L("New profile")); dlg.nameLbl:SetText(L("Profile name"))
        dlg.name:SetText(""); dlg.ok.text:SetText(L("Create"))
        dlg.action = function()
            local n, err = MP:NewProfile(dlg.name:GetText(), true)
            if n then finish("Profile created: " .. n) else Say(PERR[err] or "Error", false) end
        end
    elseif mode == "rename" then
        ShowText(false)
        dlg.title:SetText(L("Rename profile")); dlg.nameLbl:SetText(L("New name"))
        dlg.name:SetText(MP.profileName or ""); dlg.ok.text:SetText(L("Rename"))
        dlg.action = function()
            local n, err = MP:RenameProfile(dlg.name:GetText())
            if n then finish("Profile renamed: " .. n) else Say(PERR[err] or "Error", false) end
        end
    elseif mode == "delete" then
        ShowText(false)
        dlg.title:SetText(L("Delete profile")); dlg.nameLbl:SetText(L("This profile will be deleted:"))
        dlg.name:SetText(MP.profileName or ""); dlg.name:ClearFocus(); dlg.ok.text:SetText(L("Delete"))
        dlg.action = function()
            local n = MP.profileName
            if MP:DeleteProfile(n) then finish("Profile deleted: " .. n) else Say(PERR.last, false) end
        end
    elseif mode == "export" then
        ShowText(true)
        dlg.title:SetText(L("Export profile")); dlg.nameLbl:SetText(L("Profile name (saved inside the string)"))
        dlg.areaLbl:SetText(L("Select all (Ctrl+A) and copy (Ctrl+C):"))
        dlg.name:SetText(MP.profileName or ""); dlg.ok.text:SetText(L("Generate"))
        dlg.action = function()
            local nm = strtrim(dlg.name:GetText() or "")
            if nm == "" then nm = MP.profileName end
            local ok, str = pcall(MP.ExportProfile, MP, MP.profileName, nm)
            if not ok then Say("Error: " .. tostring(str), false) return end
            dlg.text:SetText(str); dlg.text:SetFocus(); dlg.text:HighlightText()
            Say("Exported. Press Ctrl+C to copy.", true)
        end
        dlg.action()
    else -- import
        ShowText(true)
        dlg.title:SetText(L("Import profile")); dlg.nameLbl:SetText(L("Profile name (optional, otherwise uses the name in the string)"))
        dlg.areaLbl:SetText(L("Paste the string here (Ctrl+V):"))
        dlg.name:SetText(""); dlg.ok.text:SetText(L("Import"))
        dlg.action = function()
            local ok, n, err = pcall(MP.ImportProfile, MP, dlg.text:GetText(), dlg.name:GetText())
            if not ok then Say("Error: " .. tostring(n), false) return end
            if n then finish("Profile imported: " .. n) else Say((PERR[err] or "Error") , false) end
        end
    end
    dlg:Show()
    if mode == "import" then dlg.text:SetFocus() elseif mode ~= "export" and mode ~= "delete" then dlg.name:SetFocus() end
end

function BUILD.profiles(parent, x, y, w, o)
    local holder = {}
    local half = floor((w - 16) / 2)
    local function names()
        local t = {}
        for _, n in ipairs(MP:ProfileList()) do t[#t + 1] = { n, n } end
        return t
    end
    local sel = SelectButton(parent, x, y, half, "Active profile")
    sel:SetScript("OnClick", function(self)
        MP:OpenMenu(self, names(), MP.profileName, function(v)
            if v ~= MP.profileName then MP._pmsg = { "Profile loaded: " .. v, true }; MP:SetProfile(v) end
        end)
    end)
    local cp = SelectButton(parent, x + half + 16, y, half, "Copy settings from")
    cp.val:SetText("...")
    cp:SetScript("OnClick", function(self)
        local t = {}
        for _, e in ipairs(names()) do if e[1] ~= MP.profileName then t[#t + 1] = e end end
        if #t == 0 then return end
        MP:OpenMenu(self, t, nil, function(v)
            MP._pmsg = { "Settings copied from: " .. v, true }; MP:CopyProfileFrom(v)
        end)
    end)

    local bw = floor((w - 4 * 8) / 5)
    local acts = { { "New", "new", true }, { "Rename", "rename" }, { "Delete", "delete" }, { "Export", "export", true }, { "Import", "import", true } }
    for i, a in ipairs(acts) do
        Btn(parent, x + (i - 1) * (bw + 8), y - 62, bw, 28, L(a[1]), function() MP:OpenProfileDialog(a[2]) end, a[3])
    end
    local msg = FS(parent, 11, THEME.muted); msg:SetPoint("TOPLEFT", x + 2, y - 100); msg:SetWidth(w - 4); msg:SetJustifyH("LEFT")
    holder.Refresh = function()
        sel.val:SetText(MP.profileName or "?")
        local m = MP._pmsg
        if m then
            MP._pmsg = nil
            local p, r = m[1]:match("^(.-: )(.*)$")
            msg:SetText(p and (L(p) .. r) or L(m[1])); msg:SetTextColor(unpack(THEME.accent))
        else msg:SetText("") end
    end
    return 120, holder
end
