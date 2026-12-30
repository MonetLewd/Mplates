local MP = _G.MonetPlates
local BUILD = MP.BUILD
local THEME, Paint, FS, Btn = MP.THEME, MP.Paint, MP.UIFS, MP.UIBtn
local max, floor = math.max, math.floor
local FLAT = [[Interface\Buttons\WHITE8X8]]
local function L(s) return MP:L(s) end

local COLW, GAP, PAD = 340, 20, 8
local FULLW = COLW * 2 + GAP

local cats, main, sc, sbar, pvBtn
local sideBtns, tabBtns, pages = {}, {}, {}
local curCat, curTab = 1, 1

------------------------------------------------------------------------
-- Páginas: grid de 2 colunas
------------------------------------------------------------------------
local WIDE = { header = true, label = true, blacklist = true, profiles = true }

-- Ordem fixa dentro de cada seção: checkboxes, seletores, cores, sliders
-- (X/Y sempre juntos, numa linha própria) e botões por último.
local RANK = { check = 1, dd = 2, media = 2, preset = 2, color = 3, slider = 4 }
local function Rank(o)
    if o.t == "slider" and o.path and (o.path:find("%.x$") or o.path:find("%.y$")) then return 5 end
    return RANK[o.t] or 6
end

local function Arrange(opts)
    local out, run = {}, {}
    local function endRun()
        for i, o in ipairs(run) do run[i] = { o = o, k = Rank(o) * 1000 + i } end
        table.sort(run, function(a, b) return a.k < b.k end)
        for _, r in ipairs(run) do out[#out + 1] = r.o end
        run = {}
    end
    for _, o in ipairs(opts) do
        if WIDE[o.t] or o.wide then endRun(); out[#out + 1] = o else run[#run + 1] = o end
    end
    endRun()
    return out
end

local function BuildPage(tab)
    local f = CreateFrame("Frame", nil, sc)
    f:SetWidth(FULLW + PAD * 2); f:SetHeight(100)
    f.widgets = {}
    local y, col, rowH, lastRank = -6, 0, 0, 0
    local function add(w) if w and w.Refresh then f.widgets[#f.widgets + 1] = w end end
    local function flush() if col > 0 then y = y - rowH; col = 0; rowH = 0 end end
    for _, o in ipairs(Arrange(tab.opts)) do
        local B = BUILD[o.t]
        if WIDE[o.t] or o.wide then
            flush(); lastRank = 0
            local h, w = B(f, PAD, y, FULLW, o)
            y = y - h; add(w)
        else
            local r = Rank(o)
            if r ~= lastRank then flush() end -- cada tipo começa numa linha nova
            lastRank = r
            local h, w = B(f, PAD + col * (COLW + GAP), y, COLW, o)
            add(w)
            rowH = max(rowH, h); col = col + 1
            if col == 2 then y = y - rowH; col = 0; rowH = 0 end
        end
    end
    flush()
    f:SetHeight(-y + 24)
    f:Hide()
    return f
end

local function RefreshPage(f)
    for _, w in ipairs(f.widgets) do w:Refresh() end
end

------------------------------------------------------------------------
-- Seleção de categoria / aba
------------------------------------------------------------------------
local function UpdatePreviewButton()
    if not pvBtn then return end
    pvBtn.text:SetText(L("Preview") .. ": " .. (MP.db.general.preview and "ON" or "OFF"))
end

local function SelectTab(i)
    local cat = cats[curCat]
    curTab = i
    local key = curCat .. ":" .. i
    for k, pf in pairs(pages) do pf:Hide() end
    if not pages[key] then pages[key] = BuildPage(cat.tabs[i]) end
    local f = pages[key]
    RefreshPage(f)
    sc:SetScrollChild(f)
    f:Show()
    sc:SetVerticalScroll(0)
    for j, b in ipairs(tabBtns) do
        if b:IsShown() then
            if j == i then b.text:SetTextColor(unpack(THEME.accent)); b.line:Show()
            else b.text:SetTextColor(unpack(THEME.muted)); b.line:Hide() end
        end
    end
end

local function SelectCategory(i, keepTab)
    curCat = i
    local cat = cats[i]
    MP.previewKey = cat.unit or "enemyNPC"
    for j, b in ipairs(sideBtns) do
        if j == i then b.bar:Show(); Paint(b, THEME.accentDim, { 0, 0, 0, 0 }); b.text:SetTextColor(unpack(THEME.text))
        else b.bar:Hide(); Paint(b, THEME.panel, { 0, 0, 0, 0 }); b.text:SetTextColor(unpack(THEME.muted)) end
    end
    -- abas horizontais da categoria
    local x = 200
    for j, tab in ipairs(cat.tabs) do
        local b = tabBtns[j]
        if not b then
            b = CreateFrame("Button", nil, main)
            b:SetHeight(28)
            b.text = FS(b, 12); b.text:SetPoint("CENTER", 0, 1)
            b.line = b:CreateTexture(nil, "OVERLAY"); b.line:SetHeight(2)
            b.line:SetPoint("BOTTOMLEFT"); b.line:SetPoint("BOTTOMRIGHT"); b.line:SetTexture(unpack(THEME.accent))
            b:SetScript("OnEnter", function(s) s.text:SetTextColor(unpack(THEME.text)) end)
            b:SetScript("OnLeave", function(s)
                if s.active then s.text:SetTextColor(unpack(THEME.accent)) else s.text:SetTextColor(unpack(THEME.muted)) end
            end)
            tabBtns[j] = b
        end
        b.text:SetText(L(tab.name))
        local w = b.text:GetStringWidth() + 22
        b:SetWidth(w); b:ClearAllPoints(); b:SetPoint("TOPLEFT", main, "TOPLEFT", x, -14)
        b:SetScript("OnClick", function() SelectTab(j) end)
        b:Show()
        x = x + w + 2
    end
    for j = #cat.tabs + 1, #tabBtns do tabBtns[j]:Hide() end
    SelectTab(keepTab and math.min(curTab, #cat.tabs) or 1)
    for j, b in ipairs(tabBtns) do b.active = (j == curTab) end
    MP:RefreshPreview()
end

function MP:RebuildUI()
    if not main then return end
    for k, pf in pairs(pages) do pf:Hide() end
    pages = {}
    for i, b in ipairs(sideBtns) do b.text:SetText(L(cats[i].name)) end
    SelectCategory(curCat, true)
    UpdatePreviewButton()
end

------------------------------------------------------------------------
-- Janela
------------------------------------------------------------------------
local function BuildWindow()
    MP:InitTheme()
    main = CreateFrame("Frame", "MonetPlatesOptions", UIParent)
    main:SetWidth(960); main:SetHeight(560); main:SetPoint("CENTER", -150, 0)
    main:SetFrameStrata("HIGH")
    Paint(main, THEME.bg, THEME.border)
    main:SetMovable(true); main:EnableMouse(true); main:RegisterForDrag("LeftButton")
    main:SetScript("OnDragStart", main.StartMoving)
    main:SetScript("OnDragStop", main.StopMovingOrSizing)
    main:Hide()
    table.insert(UISpecialFrames, "MonetPlatesOptions")
    main:SetScript("OnShow", function() MP:PreviewFollow(true) end)
    main:SetScript("OnHide", function() MP:PreviewFollow(false) end)

    -- barra lateral
    local side = CreateFrame("Frame", nil, main)
    side:SetWidth(190); side:SetPoint("TOPLEFT"); side:SetPoint("BOTTOMLEFT")
    Paint(side, THEME.panel, THEME.border)
    local a = THEME.accent
    local hex = string.format("%02x%02x%02x", floor(a[1] * 255), floor(a[2] * 255), floor(a[3] * 255))
    local title = FS(side, 20); title:SetPoint("TOPLEFT", 18, -18); title:SetText("Monet|cff" .. hex .. "Plates|r")
    local ver = FS(side, 10, THEME.muted); ver:SetPoint("TOPLEFT", 18, -44); ver:SetText("v1.6.1  -  /mplates")
    for i, cat in ipairs(cats) do
        local b = CreateFrame("Button", nil, side)
        b:SetWidth(170); b:SetHeight(34); b:SetPoint("TOPLEFT", 10, -76 - (i - 1) * 38)
        b.bar = b:CreateTexture(nil, "OVERLAY"); b.bar:SetWidth(3)
        b.bar:SetPoint("TOPLEFT"); b.bar:SetPoint("BOTTOMLEFT"); b.bar:SetTexture(unpack(THEME.accent))
        b.text = FS(b, 13); b.text:SetPoint("LEFT", 16, 0); b.text:SetText(L(cat.name))
        b:SetScript("OnEnter", function(s) if curCat ~= i then s.text:SetTextColor(unpack(THEME.text)) end end)
        b:SetScript("OnLeave", function(s) if curCat ~= i then s.text:SetTextColor(unpack(THEME.muted)) end end)
        b:SetScript("OnClick", function() SelectCategory(i) end)
        sideBtns[i] = b
    end

    -- topo: preview + fechar
    local x = Btn(main, 0, 0, 26, 26, "x", function() main:Hide() end)
    x:ClearAllPoints(); x:SetPoint("TOPRIGHT", -12, -12)
    pvBtn = Btn(main, 0, 0, 120, 26, "", function()
        MP.db.general.preview = not MP.db.general.preview
        MP:PreviewFollow(true); UpdatePreviewButton()
    end, true)
    pvBtn:ClearAllPoints(); pvBtn:SetPoint("TOPRIGHT", -46, -12)

    local sep = main:CreateTexture(nil, "ARTWORK")
    sep:SetHeight(1); sep:SetPoint("TOPLEFT", 190, -46); sep:SetPoint("TOPRIGHT", 0, -46); sep:SetTexture(unpack(THEME.border))

    -- conteúdo rolável
    sc = CreateFrame("ScrollFrame", nil, main)
    sc:SetPoint("TOPLEFT", 200, -54); sc:SetPoint("BOTTOMRIGHT", -26, 12)
    sc:EnableMouseWheel(true)
    sbar = CreateFrame("Slider", nil, main)
    sbar:SetOrientation("VERTICAL")
    sbar:SetWidth(6); sbar:SetPoint("TOPRIGHT", main, "TOPRIGHT", -12, -58); sbar:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -12, 16)
    Paint(sbar, THEME.track, THEME.border)
    sbar:SetMinMaxValues(0, 1); sbar:SetValue(0); sbar:SetValueStep(1)
    sbar:SetThumbTexture(FLAT)
    local th = sbar:GetThumbTexture(); th:SetWidth(6); th:SetHeight(48); th:SetVertexColor(a[1], a[2], a[3], 0.7)
    sbar:SetScript("OnValueChanged", function(_, v) sc:SetVerticalScroll(v) end)
    sc:SetScript("OnScrollRangeChanged", function(_, _, yr)
        sbar:SetMinMaxValues(0, max(0, yr))
        if yr <= 0 then sbar:Hide() else sbar:Show() end
    end)
    sc:SetScript("OnVerticalScroll", function(_, off) sbar:SetValue(off) end)
    sc:SetScript("OnMouseWheel", function(_, delta) sbar:SetValue(sbar:GetValue() - delta * 48) end)

    SelectCategory(curCat)
    UpdatePreviewButton()
end

function MP:RefreshOptions()
    local f = pages[curCat .. ":" .. curTab]
    if f then RefreshPage(f) end
    UpdatePreviewButton()
end

function MP:ToggleOptions()
    if not main then BuildWindow() end
    if main:IsShown() then main:Hide() else main:Show() end
end

function MP:CreateWindow(categories)
    cats = categories
    SLASH_MONETPLATES1 = "/mplates"
    SLASH_MONETPLATES2 = "/monetplates"
    SlashCmdList["MONETPLATES"] = function() MP:ToggleOptions() end

    local panel = CreateFrame("Frame", "MonetPlatesPanel", UIParent)
    panel.name = "MonetPlates"
    local pb = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    pb:SetWidth(180); pb:SetHeight(24); pb:SetPoint("TOPLEFT", 20, -20)
    pb:SetText("MonetPlates")
    pb:SetScript("OnClick", function()
        InterfaceOptionsFrame:Hide()
        HideUIPanel(GameMenuFrame)
        if not main then BuildWindow() end
        main:Show()
    end)
    InterfaceOptions_AddCategory(panel)
end
