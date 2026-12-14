-- furniture_probe5.lua — 导出 FurnitureShop Init 的 7171 项全量物品表结构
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
    print("[f5] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

log("=== 全量物品表导出探测 ===")

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Client.Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok or type(gui) ~= "table" then log("!! gui require failed"); return end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
local init = okMenu and type(menu) == "table" and menu.Init
if type(init) ~= "function" then log("!! no Init"); return end

-- 取 Init 的 upvalue 6（7171 项表）
local fullTable
if type(getupvalues) == "function" then
    local okU, list = pcall(getupvalues, init)
    if okU then fullTable = list[6] end
elseif type(debug) == "table" and debug.getupvalue then
    local _, v = debug.getupvalue(init, 6)
    fullTable = v
end
if type(fullTable) ~= "table" then log("!! upvalue 6 not table"); return end

local total = 0
for _ in pairs(fullTable) do total += 1 end
log("全量条目数: " .. total)

-- 分析条目结构：取前 3 个样本
log("=== 条目结构样本（前3个）===")
local shown = 0
for name, data in pairs(fullTable) do
    shown += 1
    if shown <= 3 then
        log("[" .. tostring(name) .. "]")
        if type(data) == "table" then
            for k, v in pairs(data) do
                local t = type(v)
                if t == "table" then
                    local n = 0 for _ in pairs(v) do n += 1 end
                    log("  " .. tostring(k) .. " = table[" .. n .. "]")
                else
                    log("  " .. tostring(k) .. " = " .. t .. "(" .. tostring(v):sub(1, 40) .. ")")
                end
            end
        else
            log("  value = " .. type(data) .. "(" .. tostring(data):sub(1, 40) .. ")")
        end
    end
end

-- 检查是否有分类字段（用于筛选本周）
log("=== 分类/时间相关字段统计 ===")
local catCount, timeCount, priceCount = 0, 0, 0
for _, data in pairs(fullTable) do
    if type(data) == "table" then
        if data.Category or data.category then catCount += 1 end
        if data.StartTime or data.EndTime then timeCount += 1 end
        if data.Price or data.CoinPrice or data.PriceGold or data.Cost then priceCount += 1 end
    end
end
log("  含Category: " .. catCount .. " / 含StartTime/EndTime: " .. timeCount .. " / 含Price: " .. priceCount)

-- 输出前 20 个条目名（确认是家具）
log("=== 前20个条目名 ===")
local n = 0
for name, _ in pairs(fullTable) do
    n += 1
    if n <= 20 then log("  " .. tostring(name)) end
end

log("=== END ===")
flush()
