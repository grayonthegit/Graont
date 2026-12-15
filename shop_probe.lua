-- 通行证领取诊断（只读；无 hook；结果显示在屏幕面板）
-- 目的：看 GetItemRanks 返回几项、每项是什么；以及 RedeemedItem 的返回值形态

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local function add(s)
    out[#out + 1] = tostring(s)
    print("[bp] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLBattlepassRead"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 350, 0, 300)
frame.Position = UDim2.new(0, 8, 0, 60)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -14, 1, -14)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "读取中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 11
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local function findRemote(name)
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj.Name == name and (obj:IsA("RemoteFunction") or obj:IsA("RemoteEvent")) then
            return obj
        end
    end
end

local ok, err = pcall(function()
    local getRanks = findRemote("Battlepass_GetItemRanks")
    local redeemed = findRemote("Battlepass_RedeemedItem")
    local hasPremium = findRemote("Battlepass_HasPremium")

    add("GetItemRanks: " .. (getRanks and getRanks.ClassName or "未找到"))
    add("RedeemedItem: " .. (redeemed and redeemed.ClassName or "未找到"))

    if hasPremium then
        local okp, p = pcall(function() return hasPremium:InvokeServer() end)
        add("HasPremium: " .. tostring(p) .. " ok=" .. tostring(okp))
    end

    if getRanks then
        local results = { pcall(function() return getRanks:InvokeServer() end) }
        add("pcall 返回 " .. #results .. " 个值（第1个是 ok）:")
        for i = 1, #results do
            local v = results[i]
            if type(v) == "table" then
                local parts = {}
                for k, val in pairs(v) do
                    parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
                end
                add("  [" .. i .. "] table{" .. table.concat(parts, ", "):sub(1, 62) .. "}")
            else
                add("  [" .. i .. "] " .. tostring(v))
            end
        end
    end

    if redeemed then
        local rg = {}
        local okG, res = pcall(function() return redeemed:InvokeServer(1) end)
        add("RedeemedItem(1) -> " .. tostring(res) .. " ok=" .. tostring(okG))
        local okG2, res2 = pcall(function() return redeemed:InvokeServer(1, true) end)
        add("RedeemedItem(1,true) -> " .. tostring(res2) .. " ok=" .. tostring(okG2))
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

label.Text = table.concat(out, "\n")
