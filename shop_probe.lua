-- 蛋商店扩充 · 探针 v5：解剖 Client.Gui 的 PetShop 模块，找蛋列表+价格
-- 只读；无 hook

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[egg5] " .. out[#out])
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
gui.Name = "MLEggProbe5"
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

local function brief(v)
    if type(v) == "table" then
        local parts = {}
        for k, val in pairs(v) do
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
            if #parts >= 3 then break end
        end
        return "{" .. table.concat(parts, ", "):sub(1, 36) .. "}"
    end
    if type(v) == "string" then return '"' .. v:sub(1, 16) .. '"' end
    if type(v) == "userdata" then
        local ok, n = pcall(function() return v.Name end)
        return ok and ("Inst:" .. tostring(n)) or "userdata"
    end
    return tostring(v)
end

local ok, err = pcall(function()
    local client = RS:FindFirstChild("Client")
    local guiMod = client and client:FindFirstChild("Gui")
    if not guiMod then add("✗ 无 Client.Gui"); return end
    local okR, guiLib = pcall(require, guiMod)
    if not okR or type(guiLib) ~= "table" then add("✗ require(Gui) 失败"); return end

    local okG, shop = pcall(function() return guiLib:Get("PetShop") end)
    if not okG or type(shop) ~= "table" then add("✗ Get(PetShop) 失败: " .. tostring(shop):sub(1, 30)); return end

    local keys = {}
    for k, v in pairs(shop) do keys[#keys + 1] = tostring(k) .. ":" .. type(v) end
    table.sort(keys)
    addWrap("PetShop 键(" .. #keys .. "): ", table.concat(keys, ","), 3)

    -- 逐个函数看 upvalue
    for _, name in ipairs({ "BuyEggCoins", "BuyEggCrystals", "Init", "Show", "RunPreviewModel" }) do
        local fn = shop[name]
        if type(fn) == "function" then
            local uvs = upvaluesOf(fn)
            local parts = {}
            for i = 1, math.min(#uvs, 8) do
                parts[#parts + 1] = i .. ":" .. type(uvs[i])
            end
            add(name .. " uv(" .. #uvs .. "): " .. table.concat(parts, " "))
            -- 表类型的 upvalue 展开一点
            for i = 1, math.min(#uvs, 8) do
                local v = uvs[i]
                if type(v) == "table" then
                    local n = 0
                    for _ in pairs(v) do n = n + 1 end
                    add("   uv" .. i .. " table(" .. n .. ") " .. brief(v))
                end
            end
        end
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 30) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
