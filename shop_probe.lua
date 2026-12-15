-- 蛋商店扩充 · 探针 v4：找蛋商店界面数据在哪
-- 只读；无 hook

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[egg4] " .. out[#out])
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
gui.Name = "MLEggProbe4"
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

local ok, err = pcall(function()
    -- 1) SharedAssets 里有什么
    local sa = RS:FindFirstChild("SharedAssets")
    if sa then
        local names = {}
        for _, c in ipairs(sa:GetChildren()) do names[#names + 1] = c.Name end
        addWrap("SharedAssets(" .. #names .. "): ", table.concat(names, ","), 3)
    else
        add("✗ 无 SharedAssets")
    end

    -- 2) Client 顶层
    local client = RS:FindFirstChild("Client")
    if client then
        local names = {}
        for _, c in ipairs(client:GetChildren()) do names[#names + 1] = c.Name end
        addWrap("Client(" .. #names .. "): ", table.concat(names, ","), 3)
    end

    -- 3) Client.Gui 库，试几个蛋/宠物界面名
    local guiMod = client and client:FindFirstChild("Gui")
    if not guiMod then add("✗ 无 Client.Gui"); return end
    local okR, guiLib = pcall(require, guiMod)
    if not okR or type(guiLib) ~= "table" then
        add("✗ require(Gui) 失败: " .. tostring(guiLib):sub(1, 30))
        return
    end

    local keys = {}
    for k, v in pairs(guiLib) do keys[#keys + 1] = tostring(k) .. ":" .. type(v) end
    table.sort(keys)
    addWrap("Gui库键(" .. #keys .. "): ", table.concat(keys, ","), 2)

    for _, nm in ipairs({ "EggShop", "Eggs", "Egg", "PetShop", "Pets", "Pet", "Shop", "ShopGui" }) do
        local okG, res = pcall(function() return guiLib:Get(nm) end)
        local t = okG and type(res) or ("ERR " .. tostring(res):sub(1, 20))
        add("Get(\"" .. nm .. "\") -> " .. t)
        if okG and type(res) == "table" then
            local ks = {}
            for k, v in pairs(res) do ks[#ks + 1] = tostring(k) end
            table.sort(ks)
            addWrap("   键: ", table.concat(ks, ","), 2)
        end
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 28) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
