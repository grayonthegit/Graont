-- shop_probe.lua v2 — 诊断版：先 dump SharedAssets 结构，再尝试多种方式读取商店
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

local cloneRef = cloneref or clonereference or function(v) return v end

log("=== 家具商店探测 v2（只读）===")
local RS = game:GetService("ReplicatedStorage")
local shared = RS:FindFirstChild("SharedAssets")
if not shared then log("!! SharedAssets not found"); return end

log("=== SharedAssets 直接子元素 ===")
for _, c in ipairs(shared:GetChildren()) do
    log("  " .. c.Name .. " [" .. c.ClassName .. "]")
    if c:IsA("Folder") then
        local sub = c:GetChildren()
        log("      children: " .. #sub .. " -> " .. (sub[1] and sub[1].Name or "none"))
    end
end

local shopObj = shared:FindFirstChild("Shop")
if not shopObj then log("!! no direct child named Shop"); return end
log("Shop object: " .. shopObj:GetFullName() .. " [" .. shopObj.ClassName .. "]")

local shop
local function tryRequire(label, value)
    if not value then return false end
    local ok, result = pcall(require, value)
    if ok and type(result) == "table" then
        shop = result
        local n = 0 for _ in pairs(result) do n += 1 end
        log(">> SUCCESS via " .. label .. " (keys: " .. n .. ")")
        return true
    end
    log("  fail " .. label .. ": " .. tostring(result):sub(1, 80))
    return false
end

tryRequire("raw", shopObj)
if not shop then tryRequire("cloneref", cloneRef(shopObj)) end
if not shop and shopObj:IsA("Folder") then
    for _, c in ipairs(shopObj:GetDescendants()) do
        if c:IsA("ModuleScript") then
            if tryRequire("descendant:" .. c.Name, cloneRef(c)) then break end
        end
    end
end

if not shop then log("!! all require attempts failed"); return end

local localShops = shop.LocalShops
if not localShops then
    log("!! LocalShops missing, shop keys:")
    for k, v in pairs(shop) do log("    " .. tostring(k) .. " = " .. type(v)) end
    return
end

log("=== 所有商店 ===")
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

log("=== END ===")
flush()
