local MP = _G.MonetPlates

local OUTLINES = { { "NONE", "None" }, { "OUTLINE", "Outline" }, { "THICKOUTLINE", "Thick outline" }, { "MONOCHROME", "Monochrome" } }
local ELITESTYLES = { { "GOLD", "Gold star" }, { "SILVER", "Silver star" }, { "STAR", "Star (marker)" }, { "SKULL", "Skull" }, { "DIAMOND", "Diamond" }, { "CIRCLE", "Circle" },
    { "TRIANGLE", "Triangle" }, { "SQUARE", "Square" }, { "MOON", "Moon" }, { "CROSS", "Cross" },
    { "NATIVE", "Native (dragon)" }, { "BOSSSKULL", "Boss skull" } }
local DECIMALS = { { 1, "1 (0.1)" }, { 2, "2 (0.01)" }, { 3, "3 (0.001 ms)" } }
local COLORMODES = { { "CUSTOM", "Custom color" }, { "REACTION", "By reaction" }, { "CLASS", "By class" }, { "BAR", "Bar color" } }

local function Concat(...)
    local out = {}
    for _, t in ipairs({ ... }) do for _, v in ipairs(t) do out[#out + 1] = v end end
    return out
end

-- Opções de um texto: fonte, tamanho, contorno, cor, preset de posição e X/Y
local function TextOpts(p, extra, noWidth)
    local o = {
        { t = "check", path = p .. ".enabled", label = "Enable" },
        { t = "media", mt = "font", path = p .. ".font", label = "Font" },
        { t = "slider", path = p .. ".size", label = "Size", min = 6, max = 32, step = 1 },
        { t = "dd", path = p .. ".outline", label = "Outline", values = OUTLINES },
        { t = "check", path = p .. ".shadow", label = "Shadow" },
    }
    for _, e in ipairs(extra or {}) do o[#o + 1] = e end
    o[#o + 1] = { t = "color", path = p .. ".color", label = "Color", alpha = true }
    o[#o + 1] = { t = "preset", path = p }
    o[#o + 1] = { t = "slider", path = p .. ".x", label = "Position X", min = -100, max = 100, step = 1 }
    o[#o + 1] = { t = "slider", path = p .. ".y", label = "Position Y", min = -100, max = 100, step = 1 }
    if not noWidth then
        o[#o + 1] = { t = "slider", path = p .. ".maxWidth", label = "Max width (0 = none)", min = 0, max = 300, step = 5 }
    end
    return o
end

local function IconOpts(p, title)
    return {
        { t = "header", label = title },
        { t = "check", path = p .. ".enabled", label = "Enable" },
        { t = "slider", path = p .. ".size", label = "Size", min = 6, max = 64, step = 1 },
        { t = "preset", path = p },
        { t = "slider", path = p .. ".x", label = "Position X", min = -100, max = 100, step = 1 },
        { t = "slider", path = p .. ".y", label = "Position Y", min = -100, max = 100, step = 1 },
    }
end

------------------------------------------------------------------------
-- Abas de um tipo de nameplate (cada tipo tem sua própria configuração)
------------------------------------------------------------------------
local function UnitTabs(key)
    local p = "units." .. key .. "."
    local friendly = key:find("friendly") ~= nil
    local tabs = {
        { name = "Mode", opts = {
            { t = "header", label = "Behavior" },
            { t = "check", path = p .. "nameOnly", label = "Name only" },
            { t = "label", label = "Name only hides the bars, level, icons, cast bar and auras. The name uses class colors (players) or reaction colors (NPCs)." },
            { t = "slider", path = p .. "scale", label = "Scale (this type)", min = 0.5, max = 2, step = 0.05 },
            { t = "reset", sections = { "units." .. key }, label = "Restore this type" },
        } },
        { name = "Health", opts = Concat({
            { t = "header", label = "Health bar" },
            { t = "slider", path = p .. "health.width", label = "Width", min = 40, max = 300, step = 1 },
            { t = "slider", path = p .. "health.height", label = "Height", min = 4, max = 50, step = 1 },
            { t = "media", mt = "statusbar", path = p .. "health.texture", label = "Texture" },
            { t = "media", mt = "statusbar", path = p .. "health.bgTexture", label = "Background texture" },
            { t = "color", path = p .. "health.bgColor", label = "Background color", alpha = true },
            { t = "media", mt = "border", path = p .. "health.border", label = "Border" },
            { t = "slider", path = p .. "health.borderSize", label = "Border thickness", min = 0, max = 8, step = 1 },
            { t = "color", path = p .. "health.borderColor", label = "Border color", alpha = true },
            { t = "header", label = "Health text" },
        }, TextOpts(p .. "hptext", {
            { t = "dd", path = p .. "hptext.format", label = "Format", values = {
                { "PERCENT", "Percentage" }, { "CURRENT", "Current" }, { "CURMAX", "Current / max" }, { "CURPCT", "Current - %" } } },
            { t = "dd", path = p .. "hptext.colorMode", label = "Color mode", values = COLORMODES },
        }), {
            { t = "reset", sections = { "units." .. key .. ".health", "units." .. key .. ".hptext" }, label = "Restore Health" },
        }) },
        { name = "Cast Bar", opts = Concat({
            { t = "header", label = "Cast bar" },
            { t = "check", path = p .. "castbar.enabled", label = "Enable" },
            { t = "slider", path = p .. "castbar.width", label = "Width (0 = health width)", min = 0, max = 300, step = 1 },
            { t = "slider", path = p .. "castbar.height", label = "Height", min = 3, max = 40, step = 1 },
            { t = "slider", path = p .. "castbar.spacing", label = "Distance from health bar", min = -20, max = 30, step = 1 },
            { t = "slider", path = p .. "castbar.x", label = "Position X", min = -100, max = 100, step = 1 },
            { t = "slider", path = p .. "castbar.y", label = "Position Y", min = -100, max = 100, step = 1 },
            { t = "media", mt = "statusbar", path = p .. "castbar.texture", label = "Texture" },
            { t = "media", mt = "statusbar", path = p .. "castbar.bgTexture", label = "Background texture" },
            { t = "color", path = p .. "castbar.bgColor", label = "Background color", alpha = true },
            { t = "media", mt = "border", path = p .. "castbar.border", label = "Border" },
            { t = "slider", path = p .. "castbar.borderSize", label = "Border thickness", min = 0, max = 8, step = 1 },
            { t = "color", path = p .. "castbar.borderColor", label = "Border color", alpha = true },
            { t = "color", path = p .. "castbar.colors.cast", label = "Cast color", alpha = true },
            { t = "color", path = p .. "castbar.colors.shielded", label = "Uninterruptible cast", alpha = true },
            { t = "header", label = "Spell icon" },
            { t = "check", path = p .. "castbar.icon.enabled", label = "Show icon" },
            { t = "dd", path = p .. "castbar.icon.position", label = "Side", values = { { "LEFT", "Left" }, { "RIGHT", "Right" } } },
            { t = "slider", path = p .. "castbar.icon.size", label = "Size", min = 8, max = 64, step = 1 },
            { t = "slider", path = p .. "castbar.icon.gap", label = "Distance from bar", min = -10, max = 30, step = 1 },
            { t = "slider", path = p .. "castbar.icon.x", label = "Position X", min = -100, max = 100, step = 1 },
            { t = "slider", path = p .. "castbar.icon.y", label = "Position Y", min = -100, max = 100, step = 1 },
            { t = "header", label = "Spell name" },
            { t = "label", label = "The spell name only shows on the target and mouseover (3.3.5 limitation)." },
        }, TextOpts(p .. "castbar.spell"), {
            { t = "header", label = "Cast time" },
        }, TextOpts(p .. "castbar.timer", {
            { t = "dd", path = p .. "castbar.timer.format", label = "Format", values = { { "REMAINING", "Remaining" }, { "BOTH", "Remaining / total" } } },
            { t = "slider", path = p .. "castbar.timer.threshold", label = "Show decimals below (s, 0 = never)", min = 0, max = 60, step = 1 },
            { t = "dd", path = p .. "castbar.timer.decimals", label = "Decimals", values = DECIMALS },
        }), {
            { t = "reset", sections = { "units." .. key .. ".castbar" }, label = "Restore Cast Bar" },
        }) },
        { name = "Auras", opts = Concat({
            { t = "header", label = "Auras" },
            { t = "label", label = "The target, mouseover and focus are read directly. Other units come from the combat log." },
            { t = "check", path = p .. "auras.enabled", label = "Enable auras" },
            { t = "header", label = "Filters" },
            { t = "check", path = p .. "auras.showDebuffs", label = "Show debuffs" },
            { t = "check", path = p .. "auras.showBuffs", label = "Show buffs" },
            { t = "check", path = p .. "auras.ownDebuffs", label = "Only my debuffs" },
            { t = "check", path = p .. "auras.ownBuffs", label = "Only my buffs" },
            { t = "check", path = p .. "auras.hideNoDuration", label = "Hide auras without duration" },
            { t = "slider", path = p .. "auras.maxDuration", label = "Max duration (0 = none)", min = 0, max = 600, step = 5 },
            { t = "header", label = "Blacklist" },
            { t = "blacklist", path = p .. "auras.blacklist" },
            { t = "header", label = "Appearance" },
            { t = "slider", path = p .. "auras.max", label = "Max icons", min = 1, max = 20, step = 1 },
            { t = "slider", path = p .. "auras.size", label = "Icon size", min = 10, max = 50, step = 1 },
            { t = "slider", path = p .. "auras.spacing", label = "Icon spacing", min = 0, max = 10, step = 1 },
            { t = "dd", path = p .. "auras.align", label = "Alignment", values = { { "CENTER", "Center" }, { "LEFT", "Left" }, { "RIGHT", "Right" } } },
            { t = "slider", path = p .. "auras.x", label = "Position X", min = -150, max = 150, step = 1 },
            { t = "slider", path = p .. "auras.y", label = "Position Y", min = -60, max = 100, step = 1 },
            { t = "slider", path = p .. "auras.borderSize", label = "Border thickness", min = 0, max = 4, step = 1 },
            { t = "check", path = p .. "auras.colorByType", label = "Color border by debuff type" },
            { t = "check", path = p .. "auras.cooldown", label = "Show cooldown animation" },
            { t = "header", label = "Time left" },
        }, TextOpts(p .. "auras.timer", {
            { t = "slider", path = p .. "auras.timer.threshold", label = "Show decimals below (s, 0 = never)", min = 0, max = 60, step = 1 },
            { t = "dd", path = p .. "auras.timer.decimals", label = "Decimals", values = DECIMALS },
        }, true), {
            { t = "header", label = "Stacks" },
        }, TextOpts(p .. "auras.stacks", nil, true), {
            { t = "reset", sections = { "units." .. key .. ".auras" }, label = "Restore Auras" },
        }) },
        { name = "Name", opts = Concat({ { t = "header", label = "Name" } },
            TextOpts(p .. "name", { { t = "dd", path = p .. "name.colorMode", label = "Color mode", values = COLORMODES } }),
            { { t = "reset", sections = { "units." .. key .. ".name" }, label = "Restore Name" } }) },
        { name = "Level", opts = Concat({ { t = "header", label = "Level" } },
            TextOpts(p .. "level", { { t = "dd", path = p .. "level.colorMode", label = "Color mode",
                values = { { "GAME", "Difficulty (game)" }, { "CUSTOM", "Custom color" }, { "REACTION", "By reaction" }, { "BAR", "Bar color" } } } }),
            { { t = "reset", sections = { "units." .. key .. ".level" }, label = "Restore Level" } }) },
        { name = "Icons", opts = Concat(
            IconOpts(p .. "raid", "Raid marker"),
            Concat(IconOpts(p .. "elite", "Elite / boss"), {
                { t = "dd", path = p .. "elite.style", label = "Elite icon", values = ELITESTYLES },
                { t = "check", path = p .. "elite.showBoss", label = "Show boss skull (level ??)" },
            }),
            { { t = "reset", sections = { "units." .. key .. ".raid", "units." .. key .. ".elite" }, label = "Restore Icons" } }) },
    }
    return tabs
end

------------------------------------------------------------------------
-- Categorias
------------------------------------------------------------------------
local GENERAL = {
    { name = "General", opts = {
        { t = "header", label = "General" },
        { t = "check", path = "general.enabled", label = "Enable MonetPlates" },
        { t = "check", path = "general.freezeHover", label = "Freeze the nameplate under the mouse (stacking)" },
        { t = "check", path = "general.classColors", label = "Class colors (players already seen)" },
        { t = "slider", path = "general.scale", label = "Global scale", min = 0.5, max = 2, step = 0.05 },
        { t = "slider", path = "general.yOffset", label = "Vertical offset", min = -50, max = 50, step = 1 },
        { t = "header", label = "Click area" },
        { t = "slider", path = "general.hitWidth", label = "Click width (0 = game default)", min = 0, max = 300, step = 1 },
        { t = "slider", path = "general.hitHeight", label = "Click height (0 = game default)", min = 0, max = 150, step = 1 },
        { t = "check", path = "general.tallFix", label = "Tall bosses (enlarges the WorldFrame)" },
        { t = "reset", sections = { "general" }, label = "Restore General" },
    } },
    { name = "Font & Language", opts = {
        { t = "header", label = "Font" },
        { t = "media", mt = "font", path = "general.font", label = "General font", apply = true },
        { t = "button", label = "Apply general font to all texts", func = function() MP:ApplyGeneralFont() end },
        { t = "header", label = "Language" },
        { t = "dd", path = "general.lang", label = "Language", values = { { "ptBR", "Português (BR)" }, { "enUS", "English (US)" } },
            after = function() MP:RebuildUI() end },
    } },
    { name = "Profiles", opts = {
        { t = "header", label = "Profiles" },
        { t = "profiles" },
    } },
    { name = "Colors", opts = {
        { t = "header", label = "Colors by reaction" },
        { t = "label", label = "Health bar colors by reaction, shared by all nameplate types." },
        { t = "color", path = "colors.hostile", label = "Hostile", alpha = true },
        { t = "color", path = "colors.neutral", label = "Neutral", alpha = true },
        { t = "color", path = "colors.friendly", label = "Friendly NPC", alpha = true },
        { t = "color", path = "colors.player", label = "Friendly player", alpha = true },
        { t = "color", path = "colors.tapped", label = "Tapped", alpha = true },
        { t = "reset", sections = { "colors" }, label = "Restore Colors" },
    } },
    { name = "Threat", opts = {
        { t = "header", label = "Threat coloring" },
        { t = "label", label = "Same states as ElvUI: secure aggro, unsecure, gaining/losing and no aggro. The target and mouseover use the unit threat API; other plates use the game's threat glow." },
        { t = "dd", path = "threat.mode", label = "Mode", values = { { "OFF", "Off" }, { "AUTO", "Automatic (tank if in tank form)" }, { "DPS", "DPS / Healer" }, { "TANK", "Tank" } } },
        { t = "check", path = "threat.onlyInCombat", label = "Only while in combat" },
        { t = "header", label = "Colors" },
        { t = "color", path = "threat.colors.good", label = "Good (tank: secure aggro / dps: no aggro)", alpha = true },
        { t = "color", path = "threat.colors.goodTransition", label = "Good transition", alpha = true },
        { t = "color", path = "threat.colors.badTransition", label = "Bad transition", alpha = true },
        { t = "color", path = "threat.colors.bad", label = "Bad (tank: no aggro / dps: has aggro)", alpha = true },
        { t = "reset", sections = { "threat" }, label = "Restore Threat" },
    } },
    { name = "Stacking", opts = {
        { t = "header", label = "Nameplate stacking" },
        { t = "check", path = "stacking.enabled", label = "Enable stacking" },
        { t = "check", path = "stacking.stackFriendly", label = "Stack friendly nameplates too" },
        { t = "check", path = "stacking.stackAuras", label = "Stack auras too (auras push other plates)" },
        { t = "slider", path = "stacking.spacing", label = "Vertical spacing", min = 0, max = 30, step = 1 },
        { t = "slider", path = "stacking.overlapX", label = "Horizontal overlap (factor)", min = 0.3, max = 1.5, step = 0.05 },
        { t = "slider", path = "stacking.speed", label = "Smoothing speed", min = 1, max = 40, step = 1 },
        { t = "slider", path = "stacking.maxOffset", label = "Max offset", min = 20, max = 500, step = 10 },
        { t = "reset", sections = { "stacking" }, label = "Restore Stacking" },
    } },
}

local TARGET = {
    { name = "Target", opts = {
        { t = "header", label = "Target nameplate" },
        { t = "slider", path = "general.targetScale", label = "Target scale", min = 0.5, max = 2, step = 0.05 },
        { t = "slider", path = "general.targetAlpha", label = "Target opacity", min = 0.1, max = 1, step = 0.05 },
        { t = "slider", path = "general.otherAlpha", label = "Other plates opacity (with target)", min = 0.1, max = 1, step = 0.05 },
        { t = "check", path = "general.clampTarget", label = "Keep the target nameplate on screen" },
        { t = "slider", path = "general.clampMargin", label = "Screen margin", min = 0, max = 100, step = 1 },
    } },
    { name = "Highlight", opts = {
        { t = "header", label = "Target border" },
        { t = "label", label = "The target uses only this border (the normal border is hidden)." },
        { t = "check", path = "highlight.target.enabled", label = "Target highlight border" },
        { t = "slider", path = "highlight.target.size", label = "Thickness", min = 1, max = 8, step = 1 },
        { t = "color", path = "highlight.target.color", label = "Color", alpha = true },
        { t = "header", label = "Target arrows" },
        { t = "check", path = "highlight.target.arrows.enabled", label = "Show arrows  > Name <" },
        { t = "dd", path = "highlight.target.arrows.style", label = "Style", values = {
            { "ANGLE", "> Name <" }, { "DOUBLE", ">> Name <<" }, { "BRACKET", "[ Name ]" }, { "DASH", "- Name -" }, { "OUT", "< Name >" } } },
        { t = "dd", path = "highlight.target.arrows.attach", label = "Attach to", values = { { "NAME", "Name" }, { "BAR", "Health bar" } } },
        { t = "slider", path = "highlight.target.arrows.size", label = "Size", min = 6, max = 40, step = 1 },
        { t = "slider", path = "highlight.target.arrows.offset", label = "Distance", min = -20, max = 40, step = 1 },
        { t = "color", path = "highlight.target.arrows.color", label = "Arrow color", alpha = true },
        { t = "header", label = "Mouseover" },
        { t = "check", path = "highlight.mouseover.enabled", label = "Mouseover highlight" },
        { t = "color", path = "highlight.mouseover.color", label = "Color", alpha = true },
        { t = "reset", sections = { "highlight" }, label = "Restore Highlight" },
    } },
}

MP:CreateWindow({
    { name = "General Options", tabs = GENERAL },
    { name = "Friendly Player", unit = "friendlyPlayer", tabs = UnitTabs("friendlyPlayer") },
    { name = "Friendly NPC", unit = "friendlyNPC", tabs = UnitTabs("friendlyNPC") },
    { name = "Enemy Player", unit = "enemyPlayer", tabs = UnitTabs("enemyPlayer") },
    { name = "Enemy NPC", unit = "enemyNPC", tabs = UnitTabs("enemyNPC") },
    { name = "Target", tabs = TARGET },
})
