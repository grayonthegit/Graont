-- furniture_probe8.lua — 读取每日家具池(21项)与购买函数内部调用的 Remote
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
    print("[f8] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

local function brief(v, depth)
    depth = depth or 0
    if depth > 2 then return "..." end
    local t = type(v)
    if t == "table" then
        local keys, n = {}, 0
        for k, val in pairs(v) do
            n += 1
            if n > 10 then table.insert(keys, "..."); break end
            table.insert(keys, tostring(k) .. "=" .. brief(val, depth + 1))
        end
        return "table[" .. n .. "]{" .. table.concat(keys, ",") .. "}"
    elseif t == "function" then return "function"
    elseif t == "Instance" then return "Inst(" .. v.Name .. ":" .. v.ClassName .. ")"
    end
    return t .. "(" .. tostring(v):sub(1, 35) .. ")"
end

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

log("=== 每日家具池与购买链路 ===")

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok then log("!! gui failed"); return end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
local init = okMenu and type(menu) == "table" and menu.Init
if type(init) ~= "function" then log("!! no Init"); return end
local uvs = getUvs(init)
local purchases = uvs and uvs[11]
if type(purchases) ~= "table" then log("!! no Purchases module"); return end

-- 调用 GetDailyFurniture 看返回值
log("=== GetDailyFurniture() 返回 ===")
local gdf = purchases.GetDailyFurniture
if type(gdf) == "function" then
    local okCall, res = pcall(gdf)
    log("  call result: " .. (okCall and brief(res, 0) or ("ERR " .. tostring(res):sub(1,60))))
    if okCall and type(res) == "table" then
        local n = 0 for _ in pairs(res) do n += 1 end
        log("  count: " .. n)
        local i = 0
        for k, v in pairs(res) do
            i += 1
            if i <= 25 then log("    " .. tostring(k) .. " = " .. brief(v, 1)) end
        end
    end
    -- upvalue 7（21项表）
    local fu = getUvs(gdf)
    if fu and type(fu[7]) == "table" then
        log("=== GetDailyFurniture upvalue[7] (21项) ===")
        local i = 0
        for k, v in pairs(fu[7]) do
            i += 1
            if i <= 25 then log("    " .. tostring(k) .. " = " .. brief(v, 1)) end
        end
    end
end

-- PromptPurchaseForTier 的 upvalue 详情（找 Remote）
log("=== PromptPurchaseForTier upvalues 详情 ===")
local ppt = purchases.PromptPurchaseForTier
if type(ppt) == "function" then
    local fu = getUvs(ppt)
    if fu then
        for i, v in ipairs(fu) do
            if i <= 10 then log("  [" .. i .. "] " .. brief(v, 1)) end
            -- 深挖 table upvalue 里的 Remote
            if type(v) == "table" then
                for k, val in pairs(v) do
                    if type(val) == "Instance" and (val:IsA("RemoteEvent") or val:IsA("RemoteFunction")) then
                        log("     >> Remote[" .. tostring(k) .. "] = " .. val:GetFullName())
                    end
                end
            end
        end
    end
    -- 函数参数个数
    if type(debug) == "table" and debug.getinfo then
        local info = debug.getinfo(ppt, "u")
        log("  nparams=" .. tostring(info and info.nparams))
    end
end

-- GetTierPrices
log("=== GetTierPrices() ===")
local gtp = purchases.GetTierPrices
if type(gtp) == "function" then
    local okCall, res = pcall(gtp)
    log("  " .. (okCall and brief(res, 0) or ("ERR " .. tostring(res):sub(1,60))))
end

log("=== END ===")
flush()
