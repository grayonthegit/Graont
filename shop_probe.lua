-- 蛋商店扩充 · 探针 v6：从 PetShop 的 7171 项物品表里筛出蛋 + 看字段
-- 只读；无 hook

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[egg6] " .. out[#out])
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
gui.Name = "MLEggProbe6"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 360, 0, 320)
frame.Position = UDim2.new(0, 8, 0, 50)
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

local ok, err = pcall(function()
    local client = RS:FindFirstChild("Client")
    local guiMod = client and client:FindFirstChild("Gui")
    local okR, guiLib = pcall(require, guiMod)
    if not okR or type(guiLib) ~= "table" then add("✗ require(Gui) 失败"); return end
    local okG, shop = pcall(function() return guiLib:Get("PetShop") end)
    if not okG or type(shop) ~= "table" then add("✗ Get(PetShop) 失败"); return end

    local uvs = upvaluesOf(shop.BuyEggCoins)
    local data = uvs[1]
    if type(data) ~= "table" then add("✗ BuyEggCoins 的 upvalue[1] 不是表"); return end

    local total = 0
    for _ in pairs(data) do total = total + 1 end
    add("物品表大小: " .. total)

    -- 筛 Egg
    local eggs = {}
    for k, v in pairs(data) do
        local ks = tostring(k)
        if string.find(string.lower(ks), "egg") then
            eggs[#eggs + 1] = ks
        end
    end
    table.sort(eggs)
    add("含 egg 的键(" .. #eggs .. "):")
    addWrap("  ", table.concat(eggs, ","), 4)

    -- 第一个蛋的字段
    if eggs[1] then
        local v = data[eggs[1]]
        add("样本 " .. eggs[1] .. " -> " .. type(v))
        if type(v) == "table" then
            local fields = {}
            for fk, fv in pairs(v) do
                local s = tostring(fk) .. "="
                if type(fv) == "table" then
                    local t = {}
                    for k2, v2 in pairs(fv) do t[#t + 1] = tostring(k2) .. ":" .. tostring(v2); if #t >= 3 then break end end
                    s = s .. "{" .. table.concat(t, ","):sub(1, 24) .. "}"
                else
                    s = s .. tostring(fv):sub(1, 20)
                end
                fields[#fields + 1] = s
            end
            table.sort(fields)
            addWrap("  字段: ", table.concat(fields, ", "), 5)
        end
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 30) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
