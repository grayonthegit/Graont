-- 家具接口 v13：只列 Housing_* 的全部动作
-- 无 hook、无 require、无购买

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local lines = {}
local function add(s)
    lines[#lines + 1] = tostring(s)
    print("[v13] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLv13"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 350, 0, 330)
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
label.TextSize = 9
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local ok, err = pcall(function()
    local names = {}
    for _, obj in ipairs(RS:GetDescendants()) do
        local cn = obj.ClassName
        if cn == "RemoteEvent" or cn == "RemoteFunction" then
            local short = string.match(obj.Name, "^Housing_(.+)$")
            if short then names[#names + 1] = short .. ":" .. (cn == "RemoteFunction" and "F" or "E") end
        end
    end

    table.sort(names)
    add("Housing 动作(" .. #names .. ")：")

    -- 每行放 3 个
    local line = ""
    local count = 0
    for _, n in ipairs(names) do
        local piece = n .. "  "
        if #line + #piece > 46 then
            add("  " .. line)
            line = ""
        end
        line = line .. piece
        count = count + 1
    end
    if line ~= "" then add("  " .. line) end
end)

if not ok then add("ERR: " .. tostring(err)) end

label.Text = table.concat(lines, "\n")
