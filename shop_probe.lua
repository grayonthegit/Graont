-- 家具接口排查 v5：去 FurnitureShop 模块里找真正的购买函数 / Remote
-- 结论依据：Crystals.GetPurchaseTiers() 里是 DevID/LiveID（Robux 水晶充值），与家具无关

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local rows = {}
local gui

local function setRow(i, text)
    local lbl = rows[i]
    if lbl then lbl.Text = tostring(text) end
    print("[家具5] " .. tostring(text))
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

local function nameOf(v)
    if type(v) == "table" then return "table" end
    local ok, isInst = pcall(function() return typeof(v) == "Instance" end)
    if ok and isInst then
        local okName, full = pcall(function() return v:GetFullName() end)
        return okName and full or v.Name
    end
    return typeOf(v)
end

-- 找 Remote（在 upvalue 里翻）
local function findRemotes(uvs, limit)
    limit = limit or 3
    local found = {}
    for i = 1, #uvs do
        local v = uvs[i]
        local ok, isRemote = pcall(function()
            return typeof(v) == "Instance" and (v:IsA("RemoteEvent") or v:IsA("RemoteFunction"))
        end)
        if ok and isRemote then
            found[#found + 1] = v:GetFullName()
            if #found >= limit then break end
        end
        if type(v) == "table" then
            for k, val in pairs(v) do
                local ok2, isR2 = pcall(function()
                    return typeof(val) == "Instance" and (val:IsA("RemoteEvent") or val:IsA("RemoteFunction"))
                end)
                if ok2 and isR2 then
                    found[#found + 1] = tostring(k) .. "=" .. val:GetFullName()
                    if #found >= limit then break end
                end
            end
        end
    end
    return found
end

local shopModule

local function buildUI()
    gui = Instance.new("ScreenGui")
    gui.Name = "MoreLifeFurnitureV5"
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
    title.Text = "家具接口 v5 · 找购买函数"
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

        local client = RS:FindFirstChild("Client")
        local guiMod = client and client:FindFirstChild("Gui")
        if not guiMod then setRow(1, "✗ 找不到 RS.Client.Gui"); return end

        local okReq, guiLib = pcall(require, guiMod)
        if not okReq or type(guiLib) ~= "table" then
            setRow(1, "✗ require Gui 失败")
            return
        end

        local okGet, shop = pcall(function() return guiLib:Get("FurnitureShop") end)
        if not okGet or type(shop) ~= "table" then
            okGet, shop = pcall(function() return guiLib.Get("FurnitureShop") end)
        end
        if not okGet or type(shop) ~= "table" then
            setRow(1, "✗ 取不到 FurnitureShop 模块")
            return
        end
        shopModule = shop

        -- 列出所有键
        local keys = {}
        for k, v in pairs(shop) do keys[#keys + 1] = tostring(k) .. ":" .. typeOf(v) end
        table.sort(keys)
        setRow(1, "模块键(" .. #keys .. "): " .. table.concat(keys, ", "):sub(1, 90))

        -- 找名字像购买的
        local buyKeys = {}
        for k, v in pairs(shop) do
            local low = string.lower(tostring(k))
            if type(v) == "function" and (string.find(low, "buy", 1, true)
                or string.find(low, "purchase", 1, true)
                or string.find(low, "confirm", 1, true)
                or string.find(low, "request", 1, true)) then
                buyKeys[#buyKeys + 1] = tostring(k)
            end
        end
        setRow(2, "购买类函数: " .. (#buyKeys > 0 and table.concat(buyKeys, ", ") or "无"))

        -- 这些函数的 upvalue 里找 Remote
        local allRemotes = {}
        for _, key in ipairs(buyKeys) do
            local fn = shop[key]
            local uvs = upvaluesOf(fn)
            local found = findRemotes(uvs, 4)
            for _, r in ipairs(found) do allRemotes[#allRemotes + 1] = key .. " → " .. r end
        end

        -- Init 里也翻一遍
        if type(shop.Init) == "function" then
            local uvs = upvaluesOf(shop.Init)
            local found = findRemotes(uvs, 4)
            for _, r in ipairs(found) do allRemotes[#allRemotes + 1] = "Init → " .. r end
        end

        if #allRemotes > 0 then
            setRow(3, "找到 Remote: " .. allRemotes[1]:sub(1, 80))
            if allRemotes[2] then setRow(4, allRemotes[2]:sub(1, 80)) end
            if allRemotes[3] then setRow(5, allRemotes[3]:sub(1, 80)) end
        else
            setRow(3, "这几个函数里没找到 Remote")
            -- 退而求其次：打印 Init 的前 6 个 upvalue 名字
            if type(shop.Init) == "function" then
                local uvs = upvaluesOf(shop.Init)
                local parts = {}
                for i = 1, math.min(#uvs, 6) do
                    parts[#parts + 1] = i .. ":" .. nameOf(uvs[i]):sub(1, 24)
                end
                setRow(4, "Init uv: " .. table.concat(parts, " "):sub(1, 80))
            end
        end
    end)

    button("看全部键", 1, Color3.fromRGB(70, 110, 200), function()
        if not shopModule then setRow(7, "先点解析"); return end
        local keys = {}
        for k, v in pairs(shopModule) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        -- 分两行显示
        setRow(6, table.concat(keys, ", "):sub(1, 90))
        setRow(7, (table.concat(keys, ", "):sub(91, 180) ~= "" and table.concat(keys, ", "):sub(91, 180)) or "-")
    end)

    button("关闭", 2, Color3.fromRGB(70, 70, 80), function()
        if gui then gui:Destroy() end
    end)
end

local ok, err = pcall(buildUI)
if not ok then print("[家具5] 面板失败: " .. tostring(err)) end
