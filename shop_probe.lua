-- 通行证诊断 v2（只读；无 hook；面板显示）
-- 目的：列出所有 Battlepass_* remote 名字，确认第 3 条轨道(值=7)走哪个接口；
--       并打印 FindNextItemTier / RedeemedItem 对 100 和 7 的结果

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local function add(s)
    out[#out + 1] = tostring(s)
    print("[bp2] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLBattlepassRead2"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 356, 0, 330)
frame.Position = UDim2.new(0, 8, 0, 55)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -14, 1, -14)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "读取中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 10
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local ok, err = pcall(function()
    -- 1) 所有 Battlepass_ 开头的 remote 名字
    local names = {}
    for _, obj in ipairs(RS:GetDescendants()) do
        local cn = obj.ClassName
        if cn == "RemoteEvent" or cn == "RemoteFunction" then
            if string.find(obj.Name, "^Battlepass_") then
                names[#names + 1] = obj.Name:gsub("^Battlepass_", "") .. (cn == "RemoteFunction" and ":F" or ":E")
            end
        end
    end
    table.sort(names)
    add("Battlepass Remotes(" .. #names .. "):")
    local line = ""
    for _, n in ipairs(names) do
        if #line + #n > 44 then add("  " .. line); line = "" end
        line = line .. n .. " "
    end
    if line ~= "" then add("  " .. line) end

    -- 2) Shared.Battlepass 模块的函数表
    local shared = RS:FindFirstChild("Shared")
    local bpMod = shared and shared:FindFirstChild("Battlepass")
    if bpMod then
        local okReq, bp = pcall(require, bpMod)
        if okReq and type(bp) == "table" then
            local keys = {}
            for k, v in pairs(bp) do
                keys[#keys + 1] = tostring(k) .. (type(v) == "function" and "()" or "=" .. type(v))
            end
            table.sort(keys)
            add("rBattlepass 键: " .. table.concat(keys, ", "):sub(1, 80))
            add("  ...续: " .. table.concat(keys, ", "):sub(81, 160))

            for _, v in ipairs({ 100, 7 }) do
                local okF, res = pcall(function() return bp:FindNextItemTier(v) end)
                add("FindNextItemTier(" .. v .. ") = " .. tostring(res) .. " ok=" .. tostring(okF))
            end
        else
            add("require(Battlepass) 失败")
        end
    else
        add("没找到 Shared.Battlepass")
    end

    -- 3) RedeemedItem 对 100 与 7 的结果
    local redeemed
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj.Name == "Battlepass_RedeemedItem" then redeemed = obj break end
    end
    if redeemed then
        for _, v in ipairs({ 100, 7 }) do
            local okA, rA = pcall(function() return redeemed:InvokeServer(v) end)
            add("RedeemedItem(" .. v .. ")=" .. tostring(rA) .. " ok=" .. tostring(okA))
            local okB, rB = pcall(function() return redeemed:InvokeServer(v, true) end)
            add("RedeemedItem(" .. v .. ",true)=" .. tostring(rB) .. " ok=" .. tostring(okB))
        end
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 22) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
