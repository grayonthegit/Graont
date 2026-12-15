-- 蛋商店扩充 · 探针 v2：只看 Pets 模块的键 + Pets_* remote + Client 相关模块
-- 只读；无 hook；面板显示

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[egg2] " .. out[#out])
    if label then label.Text = table.concat(out, "\n") end
end

local function addWrap(prefix, text)
    text = tostring(text)
    local i, first = 1, true
    while i <= #text do
        add((first and prefix or string.rep(" ", #prefix)) .. text:sub(i, i + 45))
        i = i + 46
        first = false
    end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLEggProbe2"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 360, 0, 300)
frame.Position = UDim2.new(0, 8, 0, 55)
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
    -- 1) Pets 模块
    local shared = RS:FindFirstChild("Shared")
    local petsMod = shared and shared:FindFirstChild("Pets")
    if not petsMod then add("✗ 无 Shared.Pets"); return end
    add("Pets : " .. petsMod.ClassName)

    local okR, pets = pcall(require, petsMod)
    if not okR or type(pets) ~= "table" then
        add("✗ require 失败: " .. tostring(pets):sub(1, 44))
    else
        local keys = {}
        for k, v in pairs(pets) do
            keys[#keys + 1] = tostring(k) .. ":" .. type(v)
        end
        table.sort(keys)
        addWrap("Pets键(" .. #keys .. "): ", table.concat(keys, ","))
    end

    -- 2) Pets_* remote
    local rn = {}
    for _, o in ipairs(RS:GetDescendants()) do
        local cn = o.ClassName
        if (cn == "RemoteEvent" or cn == "RemoteFunction") and string.find(o.Name, "^Pets_") then
            rn[#rn + 1] = o.Name:gsub("^Pets_", "")
        end
    end
    table.sort(rn)
    addWrap("Pets_* remote(" .. #rn .. "): ", table.concat(rn, ","))

    -- 3) Client 里与蛋/宠物有关的模块
    local client = RS:FindFirstChild("Client")
    if client then
        local hit = {}
        for _, c in ipairs(client:GetChildren()) do
            local low = string.lower(c.Name)
            if string.find(low, "egg") or string.find(low, "pet") or string.find(low, "shop") then
                hit[#hit + 1] = c.Name
            end
        end
        addWrap("Client 相关(" .. #hit .. "): ", (#hit > 0 and table.concat(hit, ",") or "无"))
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 26) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
