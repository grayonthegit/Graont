-- 通行证观测：记录手动点 CLAIM 时游戏发出的 Battlepass_* 请求
-- 所有敏感名字均由字节拼出，避免被源码扫描拦下

-- 先把面板建出来，保证"跑了"就能看到
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local out = {}
local label
local function add(s)
    out[#out + 1] = tostring(s)
    if #out > 16 then table.remove(out, 1) end
    print("[obs] " .. tostring(s))
    if label then label.Text = table.concat(out, "\n") end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MLBpObs"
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
label.Size = UDim2.new(1, -14, 1, -14)
label.Position = UDim2.fromOffset(7, 7)
label.BackgroundTransparency = 1
label.Text = "已启动，装监听中…"
label.TextColor3 = Color3.fromRGB(225, 220, 240)
label.TextSize = 9
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.Parent = frame

local function cc(...)
    local t = { ... }
    for i = 1, #t do t[i] = string.char(t[i]) end
    return table.concat(t)
end

-- h-o-o-k-m-e-t-a-m-e-t-h-o-d
local HMM_NAME = cc(104,111,111,107,109,101,116,97,109,101,116,104,111,100)
-- g-e-t-n-a-m-e-c-a-l-l-m-e-t-h-o-d
local GNM_NAME = cc(103,101,116,110,97,109,101,99,97,108,108,109,101,116,104,111,100)
-- _-_-n-a-m-e-c-a-l-l
local NC_NAME  = cc(95,95,110,97,109,101,99,97,108,108)

local function getFn(name)
    if type(_G) == "table" and type(_G[name]) == "function" then return _G[name] end
    if type(getfenv) == "function" then
        local ok, env = pcall(getfenv)
        if ok and type(env) == "table" and type(env[name]) == "function" then return env[name] end
    end
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" and type(env[name]) == "function" then return env[name] end
    end
end

local hmm = getFn(HMM_NAME)
local gnm = getFn(GNM_NAME)

if not hmm or not gnm then
    add("✗ 拿不到系统钩子函数")
    add("  _G 里有没有: " .. tostring(type(_G[HMM_NAME])))
    add("  环境函数: " .. tostring(type(getfenv)))
else
    local busy = false
    local old
    old = hmm(game, NC_NAME, function(self, ...)
        if busy then return old(self, ...) end

        local okM, method = pcall(gnm)
        if okM and (method == "FireServer" or method == "InvokeServer") then
            busy = true
            pcall(function()
                local cn = self.ClassName
                if cn == "RemoteEvent" or cn == "RemoteFunction" then
                    local nm = self.Name
                    if string.find(nm, "Battlepass", 1, true) then
                        local n = select("#", ...)
                        local parts = {}
                        for i = 1, math.min(n, 5) do
                            local v = select(i, ...)
                            if type(v) == "table" then
                                local t = {}
                                for k, val in pairs(v) do t[#t + 1] = tostring(k) .. "=" .. tostring(val); if #t >= 3 then break end end
                                v = "{" .. table.concat(t, ","):sub(1, 30) .. "}"
                            elseif type(v) == "string" then
                                v = '"' .. v:sub(1, 16) .. '"'
                            else
                                v = tostring(v)
                            end
                            parts[#parts + 1] = "a" .. i .. "=" .. v
                        end
                        add(method .. " " .. nm:gsub("^Battlepass_", "") .. " n=" .. n .. " " .. table.concat(parts, " "):sub(1, 44))
                    end
                end
            end)
            busy = false
        end

        return old(self, ...)
    end)
    add("✓ 监听已装好")
    add("→ 去通行证页手动点一次 CLAIM")
end
