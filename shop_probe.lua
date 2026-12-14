-- shop_probe.lua — 只读探测家具商店的商品池规模
-- 不购买任何物品、不 hook、不修改游戏状态
-- 结果实时写入剪贴板，执行完直接 Ctrl+V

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

log("=== 家具商店探测（只读，无需购买）===")

local RS = game:GetService("ReplicatedStorage")
local shared = RS:FindFirstChild("SharedAssets")
if not shared then log("!! SharedAssets not found"); return end
local shopModule = shared:FindFirstChild("Shop")
if not shopModule then log("!! Shop module not found"); return end

local ok, shop = pcall(function() return require(shopModule) end)
if not ok or type(shop) ~= "table" then
    log("!! require(Shop) failed: " .. tostring(shop))
    return
end
local localShops = shop.LocalShops
if not localShops then log("!! LocalShops missing"); return end

log("=== 所有商店列表 ===")
for _, s in ipairs(localShops:GetChildren()) do
    log("  " .. s.Name .. " [" .. s.ClassName .. "]")
end

log("=== 疑似家具商店的商品数 ===")
local keys = { "furniture", "furn", "house", "housing", "decor", "home" }
for _, s in ipairs(localShops:GetChildren()) do
    local name = string.lower(s.Name)
    local hit = false
    for _, k in ipairs(keys) do
        if string.find(name, k, 1, true) then hit = true break end
    end
    if hit then
        local items = s:FindFirstChild("Items")
        if items then
            local names = {}
            for _, item in ipairs(items:GetChildren()) do
                local price = item:FindFirstChild("AskingPrice")
                table.insert(names, item.Name .. (price and ("(" .. tostring(price.Value) .. ")") or ""))
            end
            log("  >>> " .. s.Name .. " : " .. #names .. " items")
            for _, n in ipairs(names) do log("      " .. n) end
        else
            log("  >>> " .. s.Name .. " : no Items folder")
        end
    end
end

log("=== 完整输出结束 ===")
flush()
