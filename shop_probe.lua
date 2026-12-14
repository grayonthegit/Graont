-- furniture_probe3.lua — dump FurnitureCategories 全部内容与 GetActive/Get 返回值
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
    print("[f3] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

local function dump(v, depth, prefix)
    depth = depth or 0
    prefix = prefix or ""
    if depth > 3 then return end
    local t = type(v)
    if t ~= "table" then
        log("  " .. prefix .. "= " .. t .. "(" .. tostring(v):sub(1, 50) .. ")")
        return
    end
    local n = 0
    for _ in pairs(v) do n += 1 end
    log("  " .. prefix .. "= table[" .. n .. "]")
    local count = 0
    for k, val in pairs(v) do
        count += 1
        if count > 15 then log("    " .. prefix .. "  ...truncated"); break end
        dump(val, depth + 1, prefix .. "." .. tostring(k))
    end
end

log("=== FurnitureCategories 探测 ===")

local worldMod = RS.WorldModules and RS.WorldModules:FindFirstChild("FurnitureCategories")
if worldMod then
    local ok, data = pcall(require, cloneRef(worldMod))
    if ok and type(data) == "table" then
        log("=== WorldModules.FurnitureCategories 完整结构 ===")
        for k, v in pairs(data) do
            log("  [" .. tostring(k) .. "]")
            dump(v, 0, "  ")
        end
    end
end

local sharedMod = RS.Shared and RS.Shared:FindFirstChild("FurnitureCategories")
if sharedMod then
    local ok, cats = pcall(require, cloneRef(sharedMod))
    if ok and type(cats) == "table" then
        log("=== Shared.FurnitureCategories 函数返回 ===")
        local okActive, active = pcall(function() return cats.GetActive() end)
        log("  GetActive() = " .. (okActive and tostring(active) or ("ERR " .. tostring(active))))
        if okActive and active then dump(active, 0, "  GetActive") end
        for _, k in ipairs({"CHRISTMAS", "SUMMER2026", "HALLOWEEN", "HALLOWEEN2026"}) do
            local okGet, res = pcall(function() return cats.Get(k) end)
            if okGet and res then
                log("  Get('" .. k .. "') OK:")
                dump(res, 0, "  ")
            end
        end
        local okIs, isR = pcall(function() return cats.IsActive("CHRISTMAS") end)
        log("  IsActive('CHRISTMAS') = " .. tostring(okIs and isR or isR))
    end
end

log("=== END ===")
flush()
