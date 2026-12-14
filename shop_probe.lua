-- 家具接口 v10：按实例结构读 Shop.LocalShops
-- 依据：主脚本用 Shop.LocalShops:FindFirstChild(name)，说明它是文件夹（不是模块）

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local function add(s)
    out[#out + 1] = tostring(s)
    print("[v10] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLv10"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 340, 0, 260)
frame.Position = UDim2.new(0, 10, 0, 80)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -16, 1, -16)
label.Position = UDim2.fromOffset(8, 8)
label.BackgroundTransparency = 1
label.Text = "读取中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 11
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local ok, err = pcall(function()
    local shared = RS:FindFirstChild("SharedAssets")
    if not shared then add("✗ 无 SharedAssets"); return end

    local shop = shared:FindFirstChild("Shop")
    if not shop then add("✗ 无 Shop"); return end
    add("Shop 类型: " .. shop.ClassName)

    local localShops = shop:FindFirstChild("LocalShops")
    if not localShops then
        add("✗ Shop 下没有 LocalShops")
        local names = {}
        for _, c in ipairs(shop:GetChildren()) do names[#names + 1] = c.Name end
        add("Shop 子项: " .. table.concat(names, ", "):sub(1, 70))
        return
    end
    add("LocalShops 类型: " .. localShops.ClassName)

    local shops = {}
    for _, c in ipairs(localShops:GetChildren()) do
        shops[#shops + 1] = c.Name
    end
    add("商店(" .. #shops .. "): " .. table.concat(shops, ", "))

    -- 逐个看 Items 数量，顺便找家具
    for _, shopFolder in ipairs(localShops:GetChildren()) do
        local items = shopFolder:FindFirstChild("Items")
        local count = 0
        local first = nil
        if items then
            for _, it in ipairs(items:GetChildren()) do
                count = count + 1
                if not first then first = it end
            end
        end
        add("  " .. shopFolder.Name .. ": " .. count .. " 件")
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

-- 只显示前 12 行，避免溢出
local shown = {}
for i = 1, math.min(#out, 12) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
