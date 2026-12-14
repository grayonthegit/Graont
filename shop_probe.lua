-- furniture_probe2.lua — 深入 dump Shared.Housing 与家具模块的结构
-- 只读，不购买，不 hook，实时写剪贴板

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[f2] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

local function brief(v, depth)
    depth = depth or 0
    if depth > 1 then return "..." end
    local t = type(v)
    if t == "table" then
        local keys, n = {}, 0
        for k, _ in pairs(v) do
            n += 1
            if n > 12 then table.insert(keys, "..."); break end
            table.insert(keys, tostring(k))
        end
        return "table[" .. n .. "]{" .. table.concat(keys, ",") .. "}"
    end
    return t .. "(" .. tostring(v):sub(1, 30) .. ")"
end

log("=== 家具模块深入探测 ===")

local modules = {
    { "Shared.Housing", RS.Shared and RS.Shared:FindFirstChild("Housing") },
    { "WorldModules.HousingConfig", RS.WorldModules and RS.WorldModules:FindFirstChild("HousingConfig") },
    { "Shared.FurnitureCategories", RS.Shared and RS.Shared:FindFirstChild("FurnitureCategories") },
    { "WorldModules.FurnitureCategories", RS.WorldModules and RS.WorldModules:FindFirstChild("FurnitureCategories") },
}

for _, entry in ipairs(modules) do
    local label, obj = entry[1], entry[2]
    log("=== " .. label .. " ===")
    if not obj then log("  !! not found"); continue end
    local ok, data = pcall(require, cloneRef(obj))
    if not ok or type(data) ~= "table" then
        log("  !! require failed: " .. tostring(data):sub(1, 60))
        continue
    end
    for k, v in pairs(data) do
        log("  " .. tostring(k) .. " : " .. brief(v, 0))
    end
end

log("=== END ===")
flush()
