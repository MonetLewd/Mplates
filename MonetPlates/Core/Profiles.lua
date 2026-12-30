local MP = _G.MonetPlates

local SETTINGS = { "general", "units", "highlight", "threat", "stacking", "colors" }
local PREFIX = "MPv1:"

local function Root() return MonetPlatesDB end

------------------------------------------------------------------------
-- Perfis
------------------------------------------------------------------------
function MP:ProfileList()
    local t = {}
    for n in pairs(Root().profiles) do t[#t + 1] = n end
    table.sort(t, function(a, b) return a:lower() < b:lower() end)
    return t
end

function MP:SetProfile(name, silent)
    local root = Root()
    local p = root.profiles[name]
    if not p then return false end
    -- migração: cores por reação eram por tipo, agora são globais
    if not p.colors and p.units and p.units.enemyNPC and p.units.enemyNPC.health and p.units.enemyNPC.health.colors then
        p.colors = self.Copy(p.units.enemyNPC.health.colors)
    end
    self.Merge(p, self.defaults)
    self.db = p
    self.profileName = name
    if self.charKey then root.chars[self.charKey] = name end
    if not silent then
        if self.RebuildUI then self:RebuildUI() end
        if self.RefreshAll then self:RefreshAll() end
    end
    return true
end

local function CleanName(n)
    n = strtrim(n or "")
    n = n:gsub("[%c]", "")
    if #n > 32 then n = n:sub(1, 32) end
    return n
end

local function Unique(name)
    local profiles = Root().profiles
    if not profiles[name] then return name end
    local i = 2
    while profiles[name .. " (" .. i .. ")"] do i = i + 1 end
    return name .. " (" .. i .. ")"
end

-- Cria um perfil novo (cópia do atual) e o ativa. Retorna o nome final.
function MP:NewProfile(name, fromDefaults)
    name = CleanName(name)
    if name == "" then return nil, "empty" end
    if Root().profiles[name] then return nil, "exists" end
    local p = fromDefaults and {} or self.Copy(self.db)
    Root().profiles[name] = p
    self:SetProfile(name)
    return name
end

function MP:RenameProfile(new)
    new = CleanName(new)
    local old = self.profileName
    if new == "" then return nil, "empty" end
    if new == old then return old end
    local root = Root()
    if root.profiles[new] then return nil, "exists" end
    root.profiles[new] = root.profiles[old]; root.profiles[old] = nil
    for k, v in pairs(root.chars) do if v == old then root.chars[k] = new end end
    self.profileName = new
    return new
end

function MP:DeleteProfile(name)
    local root = Root()
    local count = 0
    for _ in pairs(root.profiles) do count = count + 1 end
    if count <= 1 then return false end
    root.profiles[name] = nil
    for k, v in pairs(root.chars) do if v == name then root.chars[k] = nil end end
    if self.profileName == name then
        local fallback = root.profiles.Default and "Default" or self:ProfileList()[1]
        self:SetProfile(fallback)
    end
    return true
end

function MP:CopyProfileFrom(name)
    local src = Root().profiles[name]
    if not src or src == self.db then return end
    local keep = self.db
    for k in pairs(keep) do keep[k] = nil end
    for k, v in pairs(self.Copy(src)) do keep[k] = v end
    self:SetProfile(self.profileName)
end

------------------------------------------------------------------------
-- Serialização própria (sem loadstring: importar nunca executa código)
------------------------------------------------------------------------
local function Ser(v, out, depth)
    local t = type(v)
    if t == "number" then out[#out + 1] = "n" .. string.format("%.15g", v) .. ";"
    elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "boolean" then out[#out + 1] = v and "T" or "F"
    elseif t == "table" and depth < 24 then
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            local tk, tx = type(k), type(x)
            if (tk == "string" or tk == "number") and (tx == "number" or tx == "string" or tx == "boolean" or tx == "table") then
                Ser(k, out, depth + 1); Ser(x, out, depth + 1)
            end
        end
        out[#out + 1] = "}"
    end
end

local function Parse(s, i, depth)
    if depth > 24 then error("deep") end
    local c = s:sub(i, i)
    if c == "n" then
        local e = s:find(";", i, true); if not e then error("n") end
        local num = tonumber(s:sub(i + 1, e - 1)); if not num then error("n") end
        return num, e + 1
    elseif c == "s" then
        local colon = s:find(":", i, true); if not colon then error("s") end
        local len = tonumber(s:sub(i + 1, colon - 1)); if not len or len < 0 or len > 5000 then error("s") end
        if colon + len > #s then error("s") end
        return s:sub(colon + 1, colon + len), colon + len + 1
    elseif c == "T" then return true, i + 1
    elseif c == "F" then return false, i + 1
    elseif c == "{" then
        local t = {}
        i = i + 1
        while s:sub(i, i) ~= "}" do
            if i > #s then error("eof") end
            local k, v
            k, i = Parse(s, i, depth + 1)
            if type(k) ~= "string" and type(k) ~= "number" then error("key") end
            v, i = Parse(s, i, depth + 1)
            t[k] = v
        end
        return t, i + 1
    end
    error("tok")
end

------------------------------------------------------------------------
-- Base64
------------------------------------------------------------------------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64i = {}
for i = 1, 64 do B64i[B64:byte(i)] = i - 1 end

local function Enc(s)
    local out = {}
    for i = 1, #s, 3 do
        local a, b, c = s:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1, c2, c3, c4 = math.floor(n / 262144) % 64, math.floor(n / 4096) % 64, math.floor(n / 64) % 64, n % 64
        out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1)
            .. (b and B64:sub(c3 + 1, c3 + 1) or "=") .. (c and B64:sub(c4 + 1, c4 + 1) or "=")
    end
    return table.concat(out)
end

local function Dec(s)
    s = s:gsub("[^%w%+/=]", "")
    local out = {}
    for i = 1, #s, 4 do
        local a, b, c, d = s:byte(i, i + 3)
        a, b = B64i[a], B64i[b]
        if not a or not b then error("b64") end
        local cc, dd = c and B64i[c], d and B64i[d]
        local n = a * 262144 + b * 4096 + (cc or 0) * 64 + (dd or 0)
        out[#out + 1] = string.char(math.floor(n / 65536) % 256)
        if cc then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
        if dd then out[#out + 1] = string.char(n % 256) end
    end
    return table.concat(out)
end

------------------------------------------------------------------------
-- Exportar: só as diferenças em relação aos padrões
------------------------------------------------------------------------
local function Diff(db, def)
    local out
    for k, v in pairs(db) do
        local d = def and def[k]
        if type(v) == "table" then
            local sub = Diff(v, type(d) == "table" and d or nil)
            if sub then out = out or {}; out[k] = sub end
        elseif v ~= d then
            out = out or {}; out[k] = v
        end
    end
    return out
end

function MP:ExportProfile(name, asName)
    name = name or self.profileName
    local p = Root().profiles[name]
    if not p then return "" end
    local data = {}
    for _, k in ipairs(SETTINGS) do
        if type(p[k]) == "table" then data[k] = Diff(p[k], self.defaults[k]) or {} end
    end
    local out = {}
    Ser({ name = (asName and asName ~= "") and asName or name, data = data }, out, 0)
    return PREFIX .. Enc(table.concat(out))
end

-- Retorna o nome do perfil criado, ou nil + motivo
function MP:ImportProfile(str, nameOverride)
    str = strtrim(str or "")
    if str:sub(1, #PREFIX) ~= PREFIX then return nil, "format" end
    local ok, res = pcall(function()
        local raw = Dec(str:sub(#PREFIX + 1))
        local t = Parse(raw, 1, 0)
        if type(t) ~= "table" or type(t.data) ~= "table" then error("shape") end
        return t
    end)
    if not ok then return nil, "corrupt", tostring(res) end
    local p = {}
    for _, k in ipairs(SETTINGS) do
        if type(res.data[k]) == "table" then p[k] = res.data[k] end
    end
    self.Merge(p, self.defaults)
    local name = CleanName(nameOverride or "")
    if name == "" then name = CleanName(type(res.name) == "string" and res.name or "") end
    if name == "" then name = "Imported" end
    name = Unique(name)
    Root().profiles[name] = p
    self:SetProfile(name)
    return name
end
