-- 家具接口 v9（最小版：没有 hook、没有 require 链、没有按钮逻辑）
-- 目标只回答一个问题：SharedAssets.Shop 里有没有家具商店

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local function add(s)
    out[#out + 1] = tostring(s)
    print("[v9] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLv9"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 340, 0, 240)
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
    if not shared then
        add("✗ 没找到 SharedAssets")
        return
    end
    add("✓ SharedAssets")

    local shopMod = shared:FindFirstChild("Shop")
    if not shopMod then
        add("✗ SharedAssets 下没有 Shop")
        local names = {}
        for _, c in ipairs(shared:GetChildren()) do names[#names + 1] = c.Name end
        add("子项: " .. table.concat(names, ", "):sub(1, 80))
        return
    end
    add("✓ Shop 模块")

    local okReq, shop = pcall(require, shopMod)
    if not okReq or type(shop) ~= "table" then
        add("✗ require 失败")
        return
    end

    local shops = shop.LocalShops
    if type(shops) ~= "table" then
        add("✗ 没有 LocalShops")
        return
    end

    local keys = {}
    for k in pairs(shops) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    add("LocalShops(" .. #keys .. "):")
    add(table.concat(keys, ", "))

    -- 顺便找一下名字像家具的 Remote
    local remotes = {}
    for _, obj in ipairs(RS:GetDescendants()) do
        local cn = obj.ClassName
        if cn == "RemoteEvent" or cn == "RemoteFunction" then
            local low = string.lower(obj.Name)
            if string.find(low, "furn", 1, true) or string.find(low, "house", 1, true)
                or string.find(low, "decor", 1, true) then
                remotes[#remotes + 1] = obj.Name
                if #remotes >= 8 then break end
            end
        end
    end
    if #remotes > 0 then
        add("家具类 Remote: " .. table.concat(remotes, ", "))
    else
        add("没有名字像家具的 Remote")
    end
end)

if not ok then
    add("ERR: " .. tostring(err))
end

label.Text = table.concat(out, "\n")
