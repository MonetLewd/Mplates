local MP = _G.MonetPlates
local plates = MP.plates
local abs, max, min, exp = math.abs, math.max, math.min, math.exp

local BIG = 10000
local list = {}
local function bySort(a, b) return a.by < b.by end

------------------------------------------------------------------------
-- WorldFrame maior (plates de bosses altos não somem) + overlap
------------------------------------------------------------------------
function MP:ApplyWorld()
    local g = self.db.general
    local us = UIParent:GetEffectiveScale()
    local w, h = GetScreenWidth() * us, GetScreenHeight() * us
    WorldFrame:ClearAllPoints()
    if g.enabled and g.tallFix then
        WorldFrame:SetWidth(w)
        WorldFrame:SetHeight(h * 5)
        WorldFrame:SetPoint("BOTTOM")
    else
        WorldFrame:SetPoint("TOPLEFT")
        WorldFrame:SetPoint("BOTTOMRIGHT")
    end
    if g.enabled and GetCVar("nameplateAllowOverlap") == "0" then
        SetCVar("nameplateAllowOverlap", 1)
    end
end

------------------------------------------------------------------------
-- Tamanho da área clicável da plate (fora de combate)
------------------------------------------------------------------------
function MP.ApplyHitbox(d)
    if InCombatLockdown() then return end
    local g = MP.db.general
    local w = g.hitWidth > 0 and g.hitWidth or d.defW
    local h = g.hitHeight > 0 and g.hitHeight or d.defH
    if w and w > 0 and d.plate:GetWidth() ~= w then d.plate:SetWidth(w) end
    if h and h > 0 and d.plate:GetHeight() ~= h then d.plate:SetHeight(h) end
end

------------------------------------------------------------------------
-- Clamp da plate real: é ele que empilha e mantém o alvo na tela
------------------------------------------------------------------------
local function SetClamp(d, l, r, t, b)
    if d.clampOn and d.kl == l and d.kr == r and d.kt == t and d.kb == b then return end
    d.clampOn = true
    d.kl, d.kr, d.kt, d.kb = l, r, t, b
    d.plate:SetClampedToScreen(true)
    d.plate:SetClampRectInsets(l, r, t, b)
end

local function ClearClamp(d)
    if d.clampOn then
        d.clampOn = false; d.kl = nil
        d.plate:SetClampedToScreen(false)
        d.plate:SetClampRectInsets(0, 0, 0, 0)
    end
end

local function Stack(elapsed)
    local g, s = MP.db.general, MP.db.stacking
    local gy = g.yOffset
    local n = 0

    for plate, d in pairs(plates) do
        d.target = 0
        if d.visible and plate:IsShown() then
            local _, _, _, ox, oy = plate:GetPoint(1)
            if ox then
                -- aprende a relação entre o offset da âncora e o centro real (plate sem clamp)
                if not d.learned and not d.clampOn then
                    local cx, cy = plate:GetCenter()
                    if cx then d.cOffX, d.cOffY = cx - ox, cy - oy; d.learned = true end
                end
                if d.learned then
                    local pes = plate:GetEffectiveScale()
                    local es = d.f:GetEffectiveScale()
                    d.pes, d.es = pes, es
                    d.ncy = oy + d.cOffY                 -- centro natural (sem clamp)
                    d.bx = (ox + d.cOffX) * pes
                    d.by = d.ncy * pes + gy * es
                    local aura = s.stackAuras and d.aura and d.aura:IsShown()
                    d.sTop = d.hh + (aura and max(d.nameTop, d.auraTop) or d.nameTop)
                    d.sBot = d.hh
                    d.bw = (d.boxW or 140) * es * s.overlapX
                    d.noStack = (d.ukey == "friendlyPlayer" or d.ukey == "friendlyNPC") and not s.stackFriendly
                    n = n + 1; list[n] = d
                end
            end
        else
            ClearClamp(d)
        end
    end
    for i = n + 1, #list do list[i] = nil end

    if s.enabled and n > 0 then
        table.sort(list, bySort)
        for i = 1, n do
            local d = list[i]
            local ty = d.by
            local changed, guard = not d.noStack, 0
            while changed and guard < 20 do
                changed = false; guard = guard + 1
                for j = 1, i - 1 do
                    local o = list[j]
                    if not o.noStack and abs(d.bx - o.bx) < (d.bw + o.bw) * 0.5 then
                        local need = o.sTop * o.es + d.sBot * d.es + s.spacing * d.es
                        local back = d.sTop * d.es + o.sBot * o.es + s.spacing * d.es
                        local diff = ty - o.ty
                        if diff < need and diff > -back then ty = o.ty + need; changed = true end
                    end
                end
            end
            d.ty = ty
            d.target = min((ty - d.by) / d.es, s.maxOffset)
            if g.freezeHover and d.hovered then
                if not d.frz then d.frz = d.cur end
                d.target = d.frz; d.ty = d.by + d.frz * d.es
            else
                d.frz = nil
            end
        end
    end

    local k = 1 - exp(-s.speed * elapsed)
    local us = UIParent:GetEffectiveScale()
    for i = 1, n do
        local d = list[i]
        local diff = d.target - d.cur
        if abs(diff) < 0.05 then d.cur = d.target else d.cur = d.cur + diff * k end

        local plate = d.plate
        local kk = d.es / d.pes
        local raise = d.cur * kk                     -- em unidades da plate
        local ph, pw = plate:GetHeight(), plate:GetWidth()
        local natB = d.ncy - ph / 2
        local l, r, t, b = BIG, -BIG, -BIG, BIG      -- permissivo
        local on = false

        if raise > 0.5 then b = -(natB + raise); on = true end

        if d.isTarget and g.clampTarget then
            local m = g.clampMargin * us / d.pes
            local eX = d.halfW * kk - pw / 2
            local eT = (gy + d.topExt) * kk - ph / 2
            local eB = (d.botExt - gy) * kk - ph / 2
            l, r, t = -(m + eX), m + eX, m + eT
            local wanted = (raise > 0.5) and (natB + raise) or -BIG
            if m + eB > wanted then wanted = m + eB end
            b = -wanted
            on = true
        end

        if on then SetClamp(d, l, r, t, b) else ClearClamp(d) end

        -- nosso frame só segue a plate (que já foi movida pelo clamp)
        if d.posDirty or d.ay ~= gy then
            d.f:ClearAllPoints()
            d.f:SetPoint("CENTER", plate, "CENTER", 0, gy)
            d.ay, d.posDirty = gy, false
        end
    end
end

------------------------------------------------------------------------
-- Detecção das plates (WotLK não tem API de nameplates)
------------------------------------------------------------------------
local function IsNamePlate(f)
    if f:GetName() then return false end
    local o = select(2, f:GetRegions())
    if not o or o:GetObjectType() ~= "Texture" then return false end
    local tex = o:GetTexture()
    return tex and strlower(tostring(tex)) == "interface\\tooltips\\nameplate-border"
end

local function ScanChildren(...)
    for i = 1, select("#", ...) do
        local f = select(i, ...)
        if not plates[f] and IsNamePlate(f) then
            local d = MP.CreateUI(f)
            plates[f] = d
            MP:LayoutPlate(d)
        end
    end
end

------------------------------------------------------------------------
-- Cache de classes (jogadores já vistos)
------------------------------------------------------------------------
local function CacheUnit(unit)
    if UnitExists(unit) and UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local n = UnitName(unit)
        if class and n and MP.classCache[n] ~= class then
            MP.classCache[n] = class
            for _, d in pairs(plates) do d.colorDirty = true end
        end
    end
end

local function CacheRoster()
    CacheUnit("player")
    for i = 1, GetNumPartyMembers() do CacheUnit("party" .. i) end
    for i = 1, GetNumRaidMembers() do CacheUnit("raid" .. i) end
end

------------------------------------------------------------------------
-- Driver
------------------------------------------------------------------------
local numChildren = 0

function MP:Start()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    ev:RegisterEvent("PARTY_MEMBERS_CHANGED")
    ev:RegisterEvent("RAID_ROSTER_UPDATE")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("UI_SCALE_CHANGED")
    ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_TARGET_CHANGED" then CacheUnit("target")
        elseif event == "UPDATE_MOUSEOVER_UNIT" then CacheUnit("mouseover")
        elseif event == "PLAYER_REGEN_ENABLED" then
            for _, d in pairs(plates) do MP.ApplyHitbox(d) end
        elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
            MP:ApplyWorld()
        else CacheRoster() end
    end)
    CacheRoster()
    MP:ApplyWorld()

    local driver = CreateFrame("Frame")
    local upAcc = 0
    driver:SetScript("OnUpdate", function(_, elapsed)
        local n = WorldFrame:GetNumChildren()
        if n ~= numChildren then
            numChildren = n
            ScanChildren(WorldFrame:GetChildren())
        end
        if not MP.db.general.enabled then return end
        local tname = UnitExists("target") and UnitName("target") or nil
        -- conteúdo das plates: ~30x/s (plates novas atualizam na hora); posição/stacking: todo frame
        upAcc = upAcc + elapsed
        local tick = upAcc >= 0.033
        if tick then upAcc = 0 end
        for plate, d in pairs(plates) do
            if plate:IsShown() and (tick or d.force) then
                d.force = nil
                MP.UpdatePlate(d, tname)
            end
        end
        Stack(elapsed)
    end)
end
