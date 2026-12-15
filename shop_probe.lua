-- 蛋商店扩充 · 探针 v7：对比"在售蛋"与"非卖品蛋"的字段，找价格/在售标记
-- 只读；无 hook

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[egg7] " .. out[#out])
    if label then label.Text = table.concat(out, "\n") end
end

local function addWrap(prefix, text, maxLines)
    text = tostring(text)
    local i, first, n = 1, true, 0
    while i <= #text do
        if maxLines and n >= maxLines then add("  …(省略)"); break end
        add((first and prefix or string.rep(" ", #prefix)) .. text:sub(i, i + 44))
        i = i + 45
        first = false
        n = n + 1
    end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLEggProbe7"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 360, 0, 330)
frame.Position = UDim2.new(0, 8, 0, 45)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -14, 1, -14)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "扫描中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 9
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local function upvaluesOf(fn)
    local list = {}
    if type(getupvalues) == "function" then
        local ok, u = pcall(getupvalues, fn)
        if ok and type(u) == "table" then
            for i, v in ipairs(u) do list[i] = v end
            return list
        end
    end
    if type(debug) == "table" and type(debug.getupvalue) == "function" then
        local i = 1
        while true do
            local name, val = debug.getupvalue(fn, i)
            if not name then break end
            list[i] = val
            i = i + 1
        end
    end
    return list
end

local function fieldsOf(v)
    if type(v) ~= "table" then return "(" .. type(v) .. ")" end
    local f = {}
    for k, val in pairs(v) do
        f[#f + 1] = tostring(k) .. "=" .. tostring(val):sub(1, 14)
    end
    table.sort(f)
    return table.concat(f, ",")
end

local ok, err = pcall(function()
    local client = RS:FindFirstChild("Client")
    local guiMod = client and client:FindFirstChild("Gui")
    local okR, guiLib = pcall(require, guiMod)
    if not okR or type(guiLib) ~= "table" then add("✗ require(Gui) 失败"); return end
    local okG, shop = pcall(function() return guiLib:Get("PetShop") end)
    if not okG or type(shop) ~= "table" then add("✗ Get(PetShop) 失败"); return end

    local data = upvaluesOf(shop.BuyEggCoins)[1]
    if type(data) ~= "table" then add("✗ upvalue 不是表"); return end

    -- 对比样本
    for _, name in ipairs({ "StarEgg", "JungleEgg", "ChristmasEgg", "CrystalEgg", "DesertEgg", "AetherEgg" }) do
        local v = data[name]
        add(name .. " -> " .. type(v))
        if type(v) == "table" then
            addWrap("  ", fieldsOf(v), 3)
        end
    end

    -- 统计：所有 egg 条目里，带某个"可疑价格字段"的有几个
    local suspects = { "Price", "CoinPrice", "Currency", "CurrencyType", "Cost", "ShopPrice", "GoldPrice", "CrystalPrice" }
    local found = {}
    local eggCount = 0
    local fieldNames = {}
    for k, v in pairs(data) do
        if string.find(string.lower(tostring(k)), "egg") and type(v) == "table" then
            eggCount = eggCount + 1
            for fk in pairs(v) do
                fieldNames[tostring(fk)] = (fieldNames[tostring(fk)] or 0) + 1
            end
        end
    end
    add("")
    add("蛋条目数: " .. eggCount)
    local fn = {}
    for k, n in pairs(fieldNames) do fn[#fn + 1] = k .. "×" .. n end
    table.sort(fn)
    addWrap("蛋字段频次: ", table.concat(fn, ", "), 4)
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 30) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
