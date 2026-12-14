-- 家具接口排查 v6：列 Client 模块 + 钩子抓购买 Remote
-- 用法：点「解析」→ 看第 2 行有没有家具类模块名；然后在游戏里点一次购买并确认，
--       捕获到的 Remote 与参数会显示在第 5、6 行

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- 引导提示：文件只要能跑，就先显示这个，后面出错也能看到原因
local bootGui, bootLabel
pcall(function()
    bootGui = Instance.new("ScreenGui")
    bootGui.Name = "MLBoot"
    bootGui.ResetOnSpawn = false
    pcall(function() bootGui.Parent = game:GetService("CoreGui") end)
    if not bootGui.Parent then bootGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local f = Instance.new("Frame")
    f.Size = UDim2.new(0, 320, 0, 90)
    f.Position = UDim2.new(0, 10, 0, 80)
    f.BackgroundColor3 = Color3.fromRGB(30, 20, 45)
    f.BorderSizePixel = 0
    f.Parent = bootGui
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = f

    bootLabel = Instance.new("TextLabel")
    bootLabel.Size = UDim2.new(1, -16, 1, -16)
    bootLabel.Position = UDim2.fromOffset(8, 8)
    bootLabel.BackgroundTransparency = 1
    bootLabel.TextWrapped = true
    bootLabel.TextColor3 = Color3.fromRGB(235, 230, 250)
    bootLabel.TextSize = 12
    bootLabel.TextXAlignment = Enum.TextXAlignment.Left
    bootLabel.TextYAlignment = Enum.TextYAlignment.Top
    bootLabel.Font = Enum.Font.Code
    bootLabel.Text = "脚本已开始执行…"
    bootLabel.Parent = f
end)

local rows = {}
local gui
local catalog = {}
local seen = {}
local hooksInstalled = false

local function setRow(i, text)
    local lbl = rows[i]
    if lbl then lbl.Text = tostring(text) end
    print("[家具6] " .. tostring(text))
end

local function typeOf(v)
    local ok, t = pcall(function() return typeof(v) end)
    if ok and t then return t end
    return type(v)
end

local function upvaluesOf(fn)
    local out = {}
    if type(getupvalues) == "function" then
        local ok, list = pcall(getupvalues, fn)
        if ok and type(list) == "table" then
            for i, v in ipairs(list) do out[i] = v end
            return out
        end
    end
    if type(debug) == "table" and type(debug.getupvalue) == "function" then
        local i = 1
        while true do
            local name, val = debug.getupvalue(fn, i)
            if not name then break end
            out[i] = val
            i = i + 1
        end
    end
    return out
end

local function brief(v)
    if type(v) == "table" then
        local parts = {}
        for k, val in pairs(v) do
            if type(val) ~= "table" and type(val) ~= "function" then
                parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
                if #parts >= 4 then break end
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    if typeOf(v) == "Instance" then
        local ok, n = pcall(function() return v:GetFullName() end)
        return ok and n or "Instance"
    end
    return tostring(v)
end

-- 取 21 件目录（用于识别家具参数）
local function loadCatalog()
    local shared = RS:FindFirstChild("Shared")
    local mod = shared and shared:FindFirstChild("Crystals")
    if not mod then return end
    local ok, crystals = pcall(require, mod)
    if not ok or type(crystals) ~= "table" then return end
    local gdf = crystals.GetDailyFurniture
    if type(gdf) ~= "function" then return end
    local uvs = upvaluesOf(gdf)
    if type(uvs[7]) == "table" then
        for _, n in pairs(uvs[7]) do catalog[tostring(n)] = true end
    end
end

local function buildUI()
    gui = Instance.new("ScreenGui")
    gui.Name = "MoreLifeFurnitureV6"
    gui.ResetOnSpawn = false
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 356, 0, 250)
    frame.Position = UDim2.new(0, 10, 0, 80)
    frame.BackgroundColor3 = Color3.fromRGB(26, 16, 40)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 24)
    title.BackgroundTransparency = 1
    title.Text = "家具接口 v8 · 抓购买"
    title.TextColor3 = Color3.fromRGB(240, 235, 255)
    title.TextSize = 14
    title.Parent = frame

    for i = 1, 7 do
        local row = Instance.new("TextLabel")
        row.Position = UDim2.fromOffset(8, 22 + (i - 1) * 24)
        row.Size = UDim2.new(1, -16, 0, 22)
        row.BackgroundTransparency = 1
        row.Text = "-"
        row.TextColor3 = Color3.fromRGB(205, 200, 225)
        row.TextSize = 10
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextYAlignment = Enum.TextYAlignment.Top
        row.TextWrapped = false
        row.TextTruncate = Enum.TextTruncate.AtEnd
        row.Font = Enum.Font.Code
        row.Parent = frame
        rows[i] = row
    end

    local function button(text, x, color, onClick)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 106, 0, 28)
        b.Position = UDim2.fromOffset(8 + x * 114, 214)
        b.BackgroundColor3 = color
        b.Text = text
        b.TextColor3 = Color3.new(1, 1, 1)
        b.TextSize = 12
        b.BorderSizePixel = 0
        b.Parent = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        b.MouseButton1Click:Connect(function()
            local ok, err = pcall(onClick)
            if not ok then setRow(7, "ERR: " .. tostring(err):sub(1, 60)) end
        end)
    end

    button("解析", 0, Color3.fromRGB(90, 70, 200), function()
        for i = 1, 7 do setRow(i, "-") end
        loadCatalog()
        local catCount = 0
        for _ in pairs(catalog) do catCount = catCount + 1 end
        setRow(1, "目录 " .. catCount .. " 件")

        -- Client 下的模块名
        local client = RS:FindFirstChild("Client")
        local names, interesting = {}, {}
        if client then
            for _, child in ipairs(client:GetChildren()) do
                names[#names + 1] = child.Name
                local low = string.lower(child.Name)
                if string.find(low, "furn", 1, true) or string.find(low, "house", 1, true)
                    or string.find(low, "shop", 1, true) or string.find(low, "deco", 1, true)
                    or string.find(low, "store", 1, true) then
                    interesting[#interesting + 1] = child.Name
                end
            end
        end
        setRow(2, "Client(" .. #names .. "): " .. table.concat(names, ","):sub(1, 80))
        setRow(3, "家具类: " .. (#interesting > 0 and table.concat(interesting, ",") or "无"))

        -- 装钩子
        local hmm = hookmetamethod
        local gnm = getnamecallmethod
        if type(hmm) ~= "function" or type(gnm) ~= "function" then
            setRow(4, "hookmetamethod 不可用")
            return
        end
        if hooksInstalled then setRow(4, "钩子已在运行，去点购买"); return end

        local old
        local busy = false
        old = hmm(game, "__namecall", function(self, ...)
            if busy then return old(self, ...) end
            local method = gnm()
            if method ~= "FireServer" and method ~= "InvokeServer" then
                return old(self, ...)
            end

            busy = true
            pcall(function()
                local cn = self.ClassName
                if cn ~= "RemoteEvent" and cn ~= "RemoteFunction" then return end
                local args = { ... }
                -- 只记录参数里出现家具名的调用
                local hit = nil
                for i = 1, math.min(#args, 4) do
                    local a = args[i]
                    if type(a) == "string" and catalog[a] then hit = a break end
                    if type(a) == "table" then
                        for _, v in pairs(a) do
                            if type(v) == "string" and catalog[v] then hit = v break end
                        end
                        if hit then break end
                    end
                end
                if not hit then return end
                if seen[self] then return end
                seen[self] = true

                setRow(5, "★ " .. self:GetFullName():sub(1, 70))
                local parts = {}
                for i = 1, math.min(#args, 4) do
                    parts[#parts + 1] = "a" .. i .. "=" .. brief(args[i])
                end
                setRow(6, (method .. " " .. table.concat(parts, " ")):sub(1, 80))
            end)
            busy = false
            return old(self, ...)
        end)
        hooksInstalled = true
        setRow(4, "钩子已装，去游戏里点购买")
    end)

    button("关闭", 2, Color3.fromRGB(70, 70, 80), function()
        if gui then gui:Destroy() end
    end)
end

local ok, err = pcall(buildUI)
if ok then
    if bootGui then bootGui:Destroy() end
else
    print("[家具8] 面板失败: " .. tostring(err))
    if bootLabel then
        bootLabel.Text = "面板创建失败：\n" .. tostring(err)
    end
end
