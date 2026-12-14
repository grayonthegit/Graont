-- furniture_probe7.lua — 只读追踪家具购买链路：找购买函数及其 Remote 调用
-- 不购买、不 hook、不修改游戏状态，实时写剪贴板

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[f7] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

local function getUvs(fn)
    if type(getupvalues) == "function" then
        local ok, list = pcall(getupvalues, fn)
        if ok then
            local out = {}
            for i, v in ipairs(list) do out[i] = v end
            return out
        end
    elseif type(debug) == "table" and debug.getupvalue then
        local out, i = {}, 1
        while true do
            local _, v = debug.getupvalue(fn, i)
            if not _ then break end
            out[i] = v i += 1
        end
        return out
    end
end

local function brief(v)
    local t = type(v)
    if t == "table" then
        local n = 0 for _ in pairs(v) do n += 1 end
        return "table[" .. n .. "]"
    elseif t == "function" then return "function"
    elseif t == "Instance" then return "Inst(" .. v.Name .. ")"
    end
    return t .. "(" .. tostring(v):sub(1, 25) .. ")"
end

log("=== 家具购买链路探测 ===")

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Client.Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok then log("!! gui failed"); return end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
local init = okMenu and type(menu) == "table" and menu.Init
if type(init) ~= "function" then log("!! no Init"); return end

local uvs = getUvs(init)
if not uvs then log("!! no getupvalues"); return end

-- 扫描每个 upvalue table 里的购买/Cost相关函数
local keywords = { "buy", "purchase", "cost", "price", "place", "furniture", "catalog", "daily" }
for idx, uv in ipairs(uvs) do
    if type(uv) == "table" and idx ~= 6 then
        local hits = {}
        for k, v in pairs(uv) do
            local ks = string.lower(tostring(k))
            for _, kw in ipairs(keywords) do
                if string.find(ks, kw, 1, true) then
                    table.insert(hits, tostring(k) .. ":" .. type(v))
                    break
                end
            end
        end
        if #hits > 0 then
            log("=== upvalue[" .. idx .. "] 命中函数/字段 ===")
            table.sort(hits)
            log("  " .. table.concat(hits, " | "))
        end
    end
end

-- 重点：读取 Purchases 模块（upvalue 11）的购买相关函数 upvalue
local purchases = uvs[11]
if type(purchases) == "table" then
    log("=== upvalue[11] 购买函数详情 ===")
    for _, name in ipairs({"GetDailyFurniture", "GetPurchaseTierById", "PromptPurchaseForTier", "AwardCrystals"}) do
        local fn = purchases[name]
        if type(fn) == "function" then
            log("  >> " .. name .. " upvalues:")
            local fu = getUvs(fn)
            if fu then
                for i, v in ipairs(fu) do
                    if i <= 20 then log("     [" .. i .. "] " .. brief(v)) end
                end
            end
        end
    end
end

-- 查 PlaceNewFurniture 函数（upvalue 里可能在 Housing 模块）
log("=== 搜索 PlaceNewFurniture 函数 ===")
local sharedHousingObj = RS.Shared and RS.Shared:FindFirstChild("Housing")
if sharedHousingObj then
    local okH, housing = pcall(require, cloneRef(sharedHousingObj))
    if okH and type(housing) == "table" and type(housing.PlaceNewFurniture) == "function" then
        local fu = getUvs(housing.PlaceNewFurniture)
        if fu then
            for i, v in ipairs(fu) do
                if i <= 25 then log("  [" .. i .. "] " .. brief(v)) end
            end
        end
    end
end

log("=== END ===")
flush()
