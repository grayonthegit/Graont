-- 蛋商店扩充 · 探针 v3：Pets 里只挑"蛋相关"的键 + Pets_* remote + Client 相关
-- 只读；无 hook

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[egg3] " .. out[#out])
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
gui.Name = "MLEggProbe3"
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
    local shared = RS:FindFirstChild("Shared")
    local petsMod = shared and shared:FindFirstChild("Pets")
    if petsMod then
        local okR, pets = pcall(require, petsMod)
        if okR and type(pets) == "table" then
            local hit = {}
            for k, v in pairs(pets) do
                local low = string.lower(tostring(k))
                if string.find(low, "egg") or string.find(low, "price") or string.find(low, "slot")
                    or string.find(low, "variant") or string.find(low, "rarity") then
                    hit[#hit + 1] = tostring(k) .. ":" .. type(v)
                end
            end
            table.sort(hit)
            add("Pets 含 egg/price/slot/variant/rarity 的键(" .. #hit .. "):")
            addWrap("  ", table.concat(hit, ", "), 5)
        else
            add("✗ require(Pets) 失败")
        end
    end

    local rn = {}
    for _, o in ipairs(RS:GetDescendants()) do
        local cn = o.ClassName
        if (cn == "RemoteEvent" or cn == "RemoteFunction") and string.find(o.Name, "^Pets_") then
            rn[#rn + 1] = o.Name:gsub("^Pets_", "")
        end
    end
    table.sort(rn)
    add("Pets_* remote(" .. #rn .. "):")
    addWrap("  ", table.concat(rn, ", "), 4)

    local client = RS:FindFirstChild("Client")
    if client then
        local hit = {}
        for _, c in ipairs(client:GetChildren()) do
            local low = string.lower(c.Name)
            if string.find(low, "egg") or string.find(low, "pet") or string.find(low, "shop") then
                hit[#hit + 1] = c.Name
            end
        end
        add("Client 相关(" .. #hit .. "): ")
        addWrap("  ", (#hit > 0 and table.concat(hit, ", ") or "无"), 3)
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 28) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
