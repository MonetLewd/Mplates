local ADDON = ...
local MP = {}
_G.MonetPlates = MP
MP.path = "Interface\\AddOns\\" .. ADDON .. "\\"
MP.plates = {}
MP.classCache = {}
MP.UNIT_KEYS = { "friendlyPlayer", "friendlyNPC", "enemyPlayer", "enemyNPC" }

local BLANK = [[Interface\Buttons\WHITE8X8]]
MP.BLANK = BLANK

------------------------------------------------------------------------
-- Utilidades
------------------------------------------------------------------------
local function Copy(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do n[k] = Copy(v) end
    return n
end
MP.Copy = Copy

local Merge
function Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = Copy(v) else Merge(dst[k], v) end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

MP.Merge = Merge

-- Tempo: acima de 60s em minutos; abaixo do limite (threshold) mostra casas decimais (1 = décimos, 2 = centésimos, 3 = milissegundos)
function MP.FormatTime(t, threshold, decimals)
    if t < 0 then t = 0 end
    if t >= 3600 then return string.format("%dh", t / 3600) end
    if t >= 60 then return string.format("%dm", t / 60) end
    if threshold and threshold > 0 and t < threshold then
        return string.format("%." .. (decimals or 1) .. "f", t)
    end
    return string.format("%d", t)
end

------------------------------------------------------------------------
-- Defaults
------------------------------------------------------------------------
local function Text(size, point, rel, x, y, extra)
    local t = {
        enabled = true, font = "Expressway", size = size, outline = "OUTLINE", shadow = false,
        color = { 1, 1, 1, 1 }, point = point, relPoint = rel, x = x, y = y, maxWidth = 0,
    }
    if extra then for k, v in pairs(extra) do t[k] = v end end
    return t
end

-- Configuração completa de UM tipo de nameplate
local function UnitDefaults(kind)
    local friendly = kind:find("friendly") ~= nil
    local player = kind:find("Player") ~= nil
    local nameMode = player and "CLASS" or (friendly and "REACTION" or "CUSTOM")
    return {
        show = true,
        nameOnly = friendly,
        scale = 1,
        health = {
            width = 140, height = 14,
            texture = "MonetPlates Flat",
            bgTexture = "MonetPlates Flat", bgColor = { 0, 0, 0, 0.6 },
            border = "MonetPlates Pixel", borderSize = 1, borderColor = { 0, 0, 0, 1 },
            colors = {
                hostile  = { 0.89, 0.21, 0.21, 1 },
                neutral  = { 0.95, 0.80, 0.20, 1 },
                friendly = { 0.30, 0.80, 0.35, 1 },
                player   = { 0.30, 0.50, 1.00, 1 },
                tapped   = { 0.50, 0.50, 0.50, 1 },
            },
        },
        castbar = {
            enabled = not friendly,
            width = 0, height = 10, spacing = 3, x = 0, y = 0,
            texture = "MonetPlates Flat",
            bgTexture = "MonetPlates Flat", bgColor = { 0, 0, 0, 0.6 },
            border = "MonetPlates Pixel", borderSize = 1, borderColor = { 0, 0, 0, 1 },
            colors = { cast = { 1.0, 0.78, 0.2, 1 }, shielded = { 0.6, 0.6, 0.6, 1 } },
            icon = { enabled = true, position = "LEFT", size = 20, gap = 3, x = 0, y = 0 },
            spell = Text(9, "LEFT", "LEFT", 3, 0),
            timer = Text(9, "RIGHT", "RIGHT", -3, 0, { format = "REMAINING", decimals = 1, threshold = 60 }),
        },
        name = Text(11, "BOTTOMLEFT", "TOPLEFT", 0, 3, { colorMode = nameMode, maxWidth = 100 }),
        level = Text(10, "BOTTOMRIGHT", "TOPRIGHT", 0, 3, { colorMode = "GAME" }),
        hptext = Text(9, "CENTER", "CENTER", 0, 0, { format = "PERCENT", colorMode = "CUSTOM" }),
        raid = { enabled = true, size = 20, point = "BOTTOM", relPoint = "TOP", x = 0, y = 18 },
        elite = { enabled = true, style = "GOLD", bossStyle = "SKULL", size = 14, point = "LEFT", relPoint = "RIGHT", x = 3, y = 0 },
        auras = {
            enabled = not friendly,
            showDebuffs = true, showBuffs = false,
            ownDebuffs = true, ownBuffs = false, hideNoDuration = false, maxDuration = 0,
            blacklist = {},
            max = 8, size = 20, spacing = 2,
            align = "CENTER", x = 0, y = 16,
            borderSize = 1, colorByType = true, cooldown = true,
            timer = Text(9, "CENTER", "CENTER", 0, 0, { decimals = 1, threshold = 10 }),
            stacks = Text(9, "BOTTOMRIGHT", "BOTTOMRIGHT", 1, -1),
        },
    }
end

MP.defaults = {
    general = {
        enabled = true,
        lang = "ptBR",
        scale = 1,
        yOffset = 0,
        font = "Expressway",
        classColors = true,
        targetScale = 1.1,
        targetAlpha = 1, otherAlpha = 0.8,
        clampTarget = true, clampMargin = 6,
        tallFix = true,
        hitWidth = 0, hitHeight = 0,
        preview = true,
        freezeHover = false,
    },
    units = {
        friendlyPlayer = UnitDefaults("friendlyPlayer"),
        friendlyNPC = UnitDefaults("friendlyNPC"),
        enemyPlayer = UnitDefaults("enemyPlayer"),
        enemyNPC = UnitDefaults("enemyNPC"),
    },
    threat = {
        mode = "AUTO", onlyInCombat = true,
        colors = {
            good = { 0.29, 0.68, 0.30, 1 }, goodTransition = { 0.94, 0.60, 0.06, 1 },
            badTransition = { 0.85, 0.77, 0.36, 1 }, bad = { 0.78, 0.25, 0.25, 1 },
        },
    },
    highlight = {
        target = {
            enabled = true, size = 2, color = { 1, 1, 1, 0.9 },
            arrows = { enabled = false, style = "ANGLE", attach = "NAME", size = 14, offset = 3, color = { 1, 1, 1, 1 } },
        },
        mouseover = { enabled = true, color = { 1, 1, 1, 0.15 } },
    },
    stacking = {
        enabled = true, stackFriendly = false,
        spacing = 2, overlapX = 0.9, speed = 12, maxOffset = 200,
    },
}

------------------------------------------------------------------------
-- SharedMedia (LibSharedMedia-3.0 com fallback interno)
------------------------------------------------------------------------
local LSM
local internal = {
    statusbar = { ["MonetPlates Flat"] = BLANK, ["Blizzard"] = [[Interface\TargetingFrame\UI-StatusBar]] },
    border = { ["MonetPlates Pixel"] = BLANK, ["Blizzard Tooltip"] = [[Interface\Tooltips\UI-Tooltip-Border]] },
    font = {
        ["Friz Quadrata TT"] = [[Fonts\FRIZQT__.TTF]], ["Arial Narrow"] = [[Fonts\ARIALN.TTF]],
        ["Skurri"] = [[Fonts\skurri.TTF]], ["Morpheus"] = [[Fonts\MORPHEUS.TTF]],
    },
}
local fallback = { statusbar = BLANK, border = BLANK, font = STANDARD_TEXT_FONT }

function MP:InitMedia()
    LSM = LibStub and LibStub:GetLibrary("LibSharedMedia-3.0", true)
    self.LSM = LSM
    if LSM then
        for mtype, list in pairs(internal) do
            for name, path in pairs(list) do
                if not LSM:IsValid(mtype, name) then LSM:Register(mtype, name, path) end
            end
        end
        if LSM.RegisterCallback then
            LSM.RegisterCallback(self, "LibSharedMedia_Registered", function()
                if self.RefreshAll then self:RefreshAll() end
            end)
        end
    end
end

function MP:Fetch(mtype, name)
    if LSM then
        local p = LSM:Fetch(mtype, name, true)
        if p then return p end
    end
    return (internal[mtype] and internal[mtype][name]) or fallback[mtype]
end

function MP:List(mtype)
    if LSM then return LSM:List(mtype) end
    local t = {}
    for name in pairs(internal[mtype] or {}) do t[#t + 1] = name end
    table.sort(t)
    return t
end

function MP:SetFont(fs, cfg)
    local path = self:Fetch("font", cfg.font)
    local flags = cfg.outline
    if flags == "NONE" then flags = nil end
    if not fs:SetFont(path, cfg.size, flags) then fs:SetFont(STANDARD_TEXT_FONT, cfg.size, flags) end
    if cfg.shadow then fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 1) else fs:SetShadowOffset(0, 0) end
end

-- Restaura uma seção pelo caminho ("units.enemyNPC.health")
function MP:ResetSection(path)
    local keys = {}
    for k in path:gmatch("[^%.]+") do keys[#keys + 1] = k end
    local dt, st = self.db, self.defaults
    for i = 1, #keys - 1 do dt = dt[keys[i]]; st = st[keys[i]] end
    dt[keys[#keys]] = Copy(st[keys[#keys]])
    if self.RefreshAll then self:RefreshAll() end
end

-- Aplica a fonte geral em todos os textos de todos os tipos
function MP:ApplyGeneralFont()
    local f = self.db.general.font
    for _, key in ipairs(self.UNIT_KEYS) do
        local u = self.db.units[key]
        for _, c in ipairs({ u.name, u.level, u.hptext, u.castbar.spell, u.castbar.timer, u.auras.timer, u.auras.stacks }) do
            c.font = f
        end
    end
    self:RefreshAll()
end

------------------------------------------------------------------------
-- Ciclo de vida
------------------------------------------------------------------------
local OLD = { "health", "castbar", "name", "level", "hptext", "raid", "elite", "threat", "auras" }

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        MonetPlatesDB = MonetPlatesDB or {}
        local root = MonetPlatesDB
        -- migração: config global antiga -> uma cópia por tipo de nameplate
        if not root.profiles and not root.units and root.health then
            root.units = {}
            for _, key in ipairs(MP.UNIT_KEYS) do
                local u = {}
                for _, sec in ipairs(OLD) do if root[sec] then u[sec] = Copy(root[sec]) end end
                root.units[key] = u
            end
            for _, sec in ipairs(OLD) do root[sec] = nil end
        end
        -- migração: config única -> sistema de perfis
        if not root.profiles then
            local p = {}
            for k, v in pairs(root) do p[k] = v end
            for k in pairs(p) do root[k] = nil end
            root.profiles = { Default = p }
        end
        root.chars = root.chars or {}
        if not root.profiles.Default then root.profiles.Default = {} end
        local key = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
        local name = root.chars[key]
        if not name or not root.profiles[name] then name = "Default"; root.chars[key] = name end
        MP.charKey = key
        MP:SetProfile(name, true)
    elseif event == "PLAYER_LOGIN" then
        MP:InitMedia()
        if MP.Start then MP:Start() end
    end
end)
