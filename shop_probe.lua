-- 家具接口 v11：纯静态扫描（无 hook、无 require、无购买）
-- 目标：找出家具相关的 Remote 名字，以及可能承载家具逻辑的 Client 模块

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local function add(s)
    out[#out + 1] = tostring(s)
    print("[v11] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLv11"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 350, 0, 300)
frame.Position = UDim2.new(0, 8, 0, 70)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -14, 1, -14)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "扫描中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 10
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local KEYWORDS = { "furn", "house", "decor", "place", "build", "room", "buy", "purchase" }

local function matched(name)
    local low = string.lower(name)
    for _, k in ipairs(KEYWORDS) do
        if string.find(low, k, 1, true) then return true, k end
    end
    return false
end

local ok, err = pcall(function()
    -- RS 顶层
    local top = {}
    for _, c in ipairs(RS:GetChildren()) do top[#top + 1] = c.Name end
    add("RS 顶层: " .. table.concat(top, ", "):sub(1, 70))

    -- 所有 Remote 里名字匹配的
    local hits = {}
    for _, obj in ipairs(RS:GetDescendants()) do
        local cn = obj.ClassName
        if cn == "RemoteEvent" or cn == "RemoteFunction" then
            local hit, kw = matched(obj.Name)
            if hit then
                local parent = obj.Parent and obj.Parent.Name or "?"
                hits[#hits + 1] = obj.Name .. "[" .. kw .. "]@" .. parent
                if #hits >= 10 then break end
            end
        end
    end
    if #hits > 0 then
        add("匹配 Remote(" .. #hits .. "):")
        for _, h in ipairs(hits) do add("  " .. h) end
    else
        add("没有名字匹配的 Remote")
    end

    -- Client 下的模块名
    local client = RS:FindFirstChild("Client")
    if client then
        local names = {}
        for _, c in ipairs(client:GetChildren()) do
            local hit = matched(c.Name)
            names[#names + 1] = (hit and "*" or "") .. c.Name
        end
        add("Client(" .. #names .. "): " .. table.concat(names, ","):sub(1, 80))
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 16) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
