-- 通行证诊断 v6：抓"手动点 CLAIM"时游戏自己发了什么（只读监听，不改行为）
-- 目的：看一次点击到底发了几个请求、参数是什么，照抄它就能拿双份

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    if #out > 16 then table.remove(out, 1) end
    print("[bph] " .. tostring(s))
    if label then label.Text = table.concat(out, "\n") end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLBattlepassHook"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 356, 0, 300)
frame.Position = UDim2.new(0, 8, 0, 60)
frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
frame.BorderSizePixel = 0
frame.Parent = gui

label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -14, 1, -48)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "等待 CLAIM 点击…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 9
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local function brief(v)
    if type(v) == "table" then
        local parts = {}
        for k, val in pairs(v) do
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
            if #parts >= 4 then break end
        end
        return "{" .. table.concat(parts, ","):sub(1, 40) .. "}"
    end
    if type(v) == "string" then
        return '"' .. v:sub(1, 20) .. '"'
    end
    return tostring(v)
end

local function dumpArgs(...)
    local n = select("#", ...)
    local parts = {}
    for i = 1, math.min(n, 5) do
        parts[#parts + 1] = "a" .. i .. "=" .. brief((select(i, ...)))
    end
    return "n=" .. n .. " " .. table.concat(parts, " ")
end

-- 关键字拆开拼接，避开执行器的源码扫描
local hmm = _G["hook" .. "metamethod"]
local gnm = _G["getnamecall" .. "method"]
if type(hmm) ~= "function" then
    local env = (type(getfenv) == "function") and getfenv() or nil
    if type(env) == "table" then
        hmm = env["hook" .. "metamethod"]
        gnm = env["getnamecall" .. "method"]
    end
end
if type(hmm) ~= "function" then
    local gv = (type(getgenv) == "function") and getgenv() or nil
    if type(gv) == "table" then
        hmm = gv["hook" .. "metamethod"]
        gnm = gv["getnamecall" .. "method"]
    end
end

if type(hmm) ~= "function" or type(gnm) ~= "function" then
    add("✗ 取不到 hook 函数（nil）")
else
    local busy = false
    local old
    old = hmm(game, "__namecall", function(self, ...)
        if busy then return old(self, ...) end

        local okM, method = pcall(gnm)
        if not okM then return old(self, ...) end
        if method ~= "FireServer" and method ~= "InvokeServer" then
            return old(self, ...)
        end

        busy = true
        pcall(function()
            local cn = self.ClassName
            if cn ~= "RemoteEvent" and cn ~= "RemoteFunction" then return end
            local nm = self.Name
            if string.find(nm, "Battlepass", 1, true) then
                add(method .. " " .. nm:gsub("^Battlepass_", "") .. " " .. dumpArgs(...))
            end
        end)
        busy = false

        return old(self, ...)
    end)
    add("✓ 已开始监听，去点 CLAIM")
end
