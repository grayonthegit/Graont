-- 家具接口 v12：按前缀归类列出所有 Remote，找房屋/家具域
-- 无 hook、无 require、无购买

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local function add(s)
    out[#out + 1] = tostring(s)
    print("[v12] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLv12"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 350, 0, 320)
frame.Position = UDim2.new(0, 8, 0, 60)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

local label = Instance.new("TextLabel")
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
    local remotes = {}
    for _, obj in ipairs(RS:GetDescendants()) do
        local cn = obj.ClassName
        if cn == "RemoteEvent" or cn == "RemoteFunction" then
            remotes[#remotes + 1] = obj.Name
        end
    end
    add("Remote 总数: " .. #remotes)

    -- 按前缀（第一个下划线之前）归类
    local groups, order = {}, {}
    for _, name in ipairs(remotes) do
        local prefix = string.match(name, "^([^_]+)") or name
        if not groups[prefix] then groups[prefix] = {} order[#order + 1] = prefix end
        table.insert(groups[prefix], name)
    end

    table.sort(order, function(a, b) return #groups[a] > #groups[b] end)

    add("前缀(" .. #order .. "):")
    local line = ""
    for i = 1, math.min(#order, 14) do
        local p = order[i]
        local piece = p .. "(" .. #groups[p] .. ") "
        if #line + #piece > 44 then add("  " .. line); line = "" end
        line = line .. piece
    end
    if line ~= "" then add("  " .. line) end

    -- 房屋/交互/水晶 三个域的全名
    for _, domain in ipairs({ "PlayerHousing", "Housing", "Interaction", "Crystals", "Decor", "Furniture" }) do
        local list = groups[domain]
        if list then
            table.sort(list)
            add(domain .. "(" .. #list .. "):")
            local l2 = ""
            for _, n in ipairs(list) do
                local short = string.gsub(n, "^" .. domain .. "_", "")
                if #l2 + #short + 2 > 42 then add("  " .. l2); l2 = "" end
                l2 = l2 .. short .. " "
            end
            if l2 ~= "" then add("  " .. l2) end
        end
    end
end)

if not ok then add("ERR: " .. tostring(err)) end

local shown = {}
for i = 1, math.min(#out, 20) do shown[#shown + 1] = out[i] end
label.Text = table.concat(shown, "\n")
