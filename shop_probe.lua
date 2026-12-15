-- 通行证诊断 v5：监听轮换事件（ItemsAvailable / ItemsUpdated）+ 多返回值 + 参数试探
-- 只读；「试参数」按钮最多就是尝试领奖

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local t0 = os.clock()
local function add(s)
    local line = string.format("%5.1fs %s", os.clock() - t0, tostring(s))
    out[#out + 1] = line
    if #out > 26 then table.remove(out, 1) end
    print("[bp5] " .. line)
    if label then label.Text = table.concat(out, "\n") end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLBattlepassRead5"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 356, 0, 340)
frame.Position = UDim2.new(0, 8, 0, 50)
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

local function pack(...)
    return { n = select("#", ...), ... }
end

local function dumpPack(t, skipOk)
    local parts = {}
    for i = skipOk and 2 or 1, t.n or #t do
        local v = t[i]
        if type(v) == "table" then
            local sub = {}
            for k, val in pairs(v) do sub[#sub + 1] = tostring(k) .. "=" .. tostring(val); if #sub >= 3 then break end end
            parts[#parts + 1] = "{" .. table.concat(sub, ",") .. "}"
        else
            parts[#parts + 1] = tostring(v)
        end
    end
    return table.concat(parts, " | ")
end

local function byName(name)
    for _, o in ipairs(RS:GetDescendants()) do
        if o.Name == name and (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) then return o end
    end
end

local getRanks = byName("Battlepass_GetItemRanks")
local redeem = byName("Battlepass_RedeemItem")
local redeemed = byName("Battlepass_RedeemedItem")
local itemsRedeemable = byName("Battlepass_ItemsRedeemable")
local failed = byName("Battlepass_RedeemFailed")
local itemsAvailable = byName("Battlepass_ItemsAvailable")
local itemsUpdated = byName("Battlepass_ItemsUpdated")

-- 事件监听：直接看服务端推送了什么
local function watch(remote, tag)
    if not remote then add(tag .. " 不存在"); return end
    remote.OnClientEvent:Connect(function(...)
        add("EV " .. tag .. ": " .. dumpPack(pack(...), false):sub(1, 44))
    end)
end
watch(itemsAvailable, "ItemsAvailable")
watch(itemsUpdated, "ItemsUpdated")
if failed then
    failed.OnClientEvent:Connect(function(...)
        add("★ RedeemFailed: " .. dumpPack(pack(...), false):sub(1, 40))
    end)
end

local function snapshot()
    if getRanks then
        add("GetItemRanks: " .. dumpPack(pack(pcall(function() return getRanks:InvokeServer() end)), true):sub(1, 44))
    end
    if itemsRedeemable then
        add("ItemsRedeemable: " .. dumpPack(pack(pcall(function() return itemsRedeemable:InvokeServer() end)), true):sub(1, 44))
    end
end

snapshot()

local function button(text, x, color, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 112, 0, 28)
    b.Position = UDim2.fromOffset(8 + x * 114, 304)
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
        if not ok then add("ERR: " .. tostring(err):sub(1, 40)) end
    end)
end

button("刷新", 0, Color3.fromRGB(70, 110, 200), function()
    snapshot()
end)

button("试参数", 1, Color3.fromRGB(180, 60, 110), function()
    if not redeem then add("无 RedeemItem"); return end
    local variants = { { 8, true, 2 }, { 8, 2 }, { 8, true, "B" }, { 8, true, "A" } }
    task.spawn(function()
        for _, v in ipairs(variants) do
            local args = {}
            for i = 1, #v do args[i] = v[i] end
            add("Fire(" .. dumpPack(pack(table.unpack(args)), false):sub(1, 24) .. ")")
            pcall(function() redeem:FireServer(table.unpack(args)) end)
            task.wait(0.6)
        end
        add("==== 试完 ====")
    end)
end)

button("关闭", 2, Color3.fromRGB(70, 70, 80), function()
    if gui then gui:Destroy() end
end)
