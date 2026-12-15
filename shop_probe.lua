-- 通行证诊断 v3：找 "自动领取" 的正确入口
-- 只读 + 两个可选测试按钮（点了可能领取奖励，不会消耗货币）

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    print("[bp3] " .. tostring(s))
    if label then label.Text = table.concat(out, "\n") end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLBattlepassRead3"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 356, 0, 330)
frame.Position = UDim2.new(0, 8, 0, 55)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -14, 1, -76)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "读取中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 9
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local function brief(v, depth)
    depth = depth or 0
    if type(v) == "table" then
        if depth > 1 then return "{…}" end
        local parts = {}
        for k, val in pairs(v) do
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
            if #parts >= 5 then break end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return tostring(v)
end

local function button(text, x, color, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 112, 0, 28)
    b.Position = UDim2.fromOffset(8 + x * 114, 296)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.Parent = frame
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = b
    b.MouseButton1Click:Connect(function()
        local ok, err = pcall(onClick)
        if not ok then add("ERR: " .. tostring(err):sub(1, 60)) end
    end)
end

local redeemed, redeem, bp
for _, obj in ipairs(RS:GetDescendants()) do
    if obj.Name == "Battlepass_RedeemedItem" then redeemed = obj
    elseif obj.Name == "Battlepass_RedeemItem" then redeem = obj end
end
do
    local shared = RS:FindFirstChild("Shared")
    local m = shared and shared:FindFirstChild("Battlepass")
    if m then
        local ok, res = pcall(require, m)
        if ok then bp = res end
    end
end

-- 监听 "领取失败" 事件
do
    local failed
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj.Name == "Battlepass_RedeemFailed" then failed = obj break end
    end
    if failed then
        failed.OnClientEvent:Connect(function(...)
            local a = { ... }
            local parts = {}
            for i = 1, math.min(#a, 3) do parts[#parts + 1] = tostring(a[i]) end
            add("★ RedeemFailed: " .. table.concat(parts, " | "):sub(1, 50))
        end)
    end
end

-- 读 ItemsRedeemable
pcall(function()
    local ir
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj.Name == "Battlepass_ItemsRedeemable" then ir = obj break end
    end
    if not ir then add("没找到 ItemsRedeemable"); return end
    local okR, res = pcall(function() return ir:InvokeServer() end)
    if not okR then add("ItemsRedeemable 调用失败: " .. tostring(res):sub(1, 40)); return end
    if type(res) ~= "table" then add("ItemsRedeemable 返回: " .. type(res) .. " " .. tostring(res):sub(1, 30)); return end
    local n = 0
    for _ in pairs(res) do n = n + 1 end
    add("ItemsRedeemable 返回 " .. n .. " 项:")
    local i = 0
    for k, v in pairs(res) do
        i = i + 1
        if i <= 6 then add("  [" .. tostring(k) .. "] " .. brief(v)) end
    end
end)

button("试 AutoClaim", 0, Color3.fromRGB(90, 70, 200), function()
    if not bp or type(bp.AutoClaimUnclaimedItems) ~= "function" then add("没有 AutoClaimUnclaimedItems"); return end
    add("调用 AutoClaimUnclaimedItems() ...")
    local ok, err = pcall(function() return bp:AutoClaimUnclaimedItems() end)
    add(ok and "✓ 调用完成" or ("✗ " .. tostring(err):sub(1, 50)))
end)

button("再读状态", 1, Color3.fromRGB(70, 110, 200), function()
    if redeemed then
        for _, v in ipairs({ 8, 100, 7 }) do
            local okA, rA = pcall(function() return redeemed:InvokeServer(v) end)
            local okB, rB = pcall(function() return redeemed:InvokeServer(v, true) end)
            add("Redeemed(" .. v .. ")=" .. tostring(rA) .. " / (true)=" .. tostring(rB))
        end
    end
end)

button("领 8(付费)", 2, Color3.fromRGB(180, 60, 110), function()
    if not redeem then add("没有 RedeemItem"); return end
    add("FireServer(8, true) ...")
    local ok, err = pcall(function() return redeem:FireServer(8, true) end)
    add(ok and "✓ 已发送" or ("✗ " .. tostring(err):sub(1, 50)))
end)
