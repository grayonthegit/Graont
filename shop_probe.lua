-- shop_probe.lua v3 — Shop 是 Folder，直接读子对象，不需要 require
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
    print("[shop] " .. line)
    flush()
end

log("=== 家具商店探测 v3（只读）===")
local RS = game:GetService("ReplicatedStorage")
local shared = RS:FindFirstChild("SharedAssets")
local shopFolder = shared and shared:FindFirstChild("Shop")
if not shopFolder then log("!! Shop folder not found"); return end

log("=== Shop folder 子元素 ===")
for _, c in ipairs(shopFolder:GetChildren()) do
    log("  " .. c.Name .. " [" .. c.ClassName .. "]")
end

local localShops = shopFolder:FindFirstChild("LocalShops")
if not localShops then
    log("!! LocalShops 不是直接子元素，尝试 Shops")
    localShops = shopFolder:FindFirstChild("Shops")
end
if not localShops then log("!! no LocalShops/Shops folder"); return end

log("=== 商店列表 (" .. localShops.Name .. ") ===")
for _, s in ipairs(localShops:GetChildren()) do
    log("  " .. s.Name .. " [" .. s.ClassName .. "]")
end

log("=== 疑似家具商店 ===")
local keys = { "furniture", "furn", "house", "housing", "decor", "home" }
for _, s in ipairs(localShops:GetChildren()) do
    local name = string.lower(s.Name)
    local hit = false
    for _, k in ipairs(keys) do
        if string.find(name, k, 1, true) then hit = true break end
    end
    if hit then
        log("  >>> 命中: " .. s.Name)
        for _, c in ipairs(s:GetChildren()) do
            log("      child: " .. c.Name .. " [" .. c.ClassName .. "]")
        end
        local items = s:FindFirstChild("Items")
        if items then
            local list = items:GetChildren()
            log("  >>> " .. s.Name .. ".Items : " .. #list .. " items")
            for _, item in ipairs(list) do
                local price = item:FindFirstChild("AskingPrice")
                log("      " .. item.Name .. (price and ("(" .. tostring(price.Value) .. ")") or ""))
            end
        else
            log("  >>> no Items folder")
        end
    end
end

log("=== END ===")
flush()
