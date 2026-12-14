-- furniture_probe6.lua — 统计全量家具（Type=Furniture），找本周筛选依据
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
    print("[f6] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

log("=== 全量家具统计 ===")

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Client.Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok or type(gui) ~= "table" then log("!! gui failed"); return end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
local init = okMenu and type(menu) == "table" and menu.Init
if type(init) ~= "function" then log("!! no Init"); return end

local fullTable
if type(getupvalues) == "function" then
    local okU, list = pcall(getupvalues, init)
    if okU then fullTable = list[6] end
elseif type(debug) == "table" and debug.getupvalue then
    _, fullTable = debug.getupvalue(init, 6)
end
if type(fullTable) ~= "table" then log("!! no upvalue6 table"); return end

-- 统计 Type=Furniture
local furniture = {}
for name, data in pairs(fullTable) do
    if type(data) == "table" and data.Type == "Furniture" then
        furniture[name] = data
    end
end
local fCount = 0 for _ in pairs(furniture) do fCount += 1 end
log("Type=Furniture 总数: " .. fCount)

-- 字段全集统计
local fields = {}
for _, data in pairs(furniture) do
    for k, _ in pairs(data) do fields[k] = (fields[k] or 0) + 1 end
end
log("=== 家具条目字段出现次数 ===")
local flist = {}
for k, c in pairs(fields) do table.insert(flist, k .. ":" .. c) end
table.sort(flist)
log("  " .. table.concat(flist, " | "))

-- FurnitureSet 分布
local sets = {}
for _, data in pairs(furniture) do
    local s = data.FurnitureSet or "(none)"
    sets[s] = (sets[s] or 0) + 1
end
log("=== FurnitureSet 分布 ===")
local slist = {}
for k, c in pairs(sets) do table.insert(slist, k .. ":" .. c) end
table.sort(slist, function(a,b)
    local ca, cb = tonumber(a:match(":(%d+)$")), tonumber(b:match(":(%d+)$"))
    return ca > cb
end)
for _, s in ipairs(slist) do log("  " .. s) end

-- Catalog 字段分布
local catT, catF = 0, 0
for _, data in pairs(furniture) do
    if data.Catalog then catT += 1 else catF += 1 end
end
log("Catalog=true: " .. catT .. " / false/nil: " .. catF)

-- 本周判断：查 Start 函数 upvalue 1（12项表，可能是分类配置）
log("=== Start upvalue 1（12项表）===")
local startFn = type(menu) == "table" and menu.Start
if type(startFn) == "function" then
    local uv1
    if type(getupvalues) == "function" then
        local okU, list = pcall(getupvalues, startFn)
        if okU then uv1 = list[1] end
    elseif type(debug) == "table" and debug.getupvalue then
        _, uv1 = debug.getupvalue(startFn, 1)
    end
    if type(uv1) == "table" then
        for i, v in ipairs(uv1) do
            if type(v) == "table" then
                local parts = {}
                for k, val in pairs(v) do
                    table.insert(parts, tostring(k) .. "=" .. tostring(val):sub(1, 25))
                end
                log("  [" .. i .. "] " .. table.concat(parts, ","))
            else
                log("  [" .. i .. "] " .. type(v) .. "(" .. tostring(v):sub(1, 40) .. ")")
            end
        end
    end
end

log("=== END ===")
flush()
