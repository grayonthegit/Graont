-- 家具接口排查 v4：直接看 GetPurchaseTiers() 里到底有什么
-- 固定 7 行，不滚动，手机一屏可见

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local rows = {}
local gui

local function setRow(i, text)
    local lbl = rows[i]
    if lbl then lbl.Text = tostring(text) end
    print("[家具4] " .. tostring(text))
end

local function typeOf(v)
    local ok, t = pcall(function() return typeof(v) end)
    if ok and t then return t end
    return type(v)
end

local function brief(t, maxFields)
    maxFields = maxFields or 5
    if type(t) ~= "table" then return typeOf(t) end
    local parts = {}
    for k, v in pairs(t) do
        if type(v) ~= "table" and type(v) ~= "function" then
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
            if #parts >= maxFields then break end
        end
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local Crystals
do
    local shared = RS:FindFirstChild("Shared")
    local mod = shared and shared:FindFirstChild("Crystals")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then Crystals = res end
    end
end

local matchedTier, matchedName, matchedStyle

local function buildUI()
    gui = Instance.new("ScreenGui")
    gui.Name = "MoreLifeFurnitureV4"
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
    title.Text = "家具接口 v4 · tiers 结构"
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
        if not Crystals then setRow(1, "✗ Crystals 未加载"); return end

        local okT, tiers = pcall(Crystals.GetPurchaseTiers)
        if not okT or type(tiers) ~= "table" then
            setRow(1, "GetPurchaseTiers 失败: " .. tostring(tiers):sub(1, 40))
            return
        end

        local keys = {}
        for k in pairs(tiers) do keys[#keys + 1] = k end
        setRow(1, "tiers 数量=" .. #keys .. " 键类型=" .. typeOf(keys[1]))

        -- 前两条样本
        local shown = 0
        local samples = {}
        for k, v in pairs(tiers) do
            shown = shown + 1
            samples[shown] = { k, v }
            if shown >= 2 then break end
        end

        if samples[1] then
            setRow(2, "k1=" .. tostring(samples[1][1]) .. " v1=" .. brief(samples[1][2], 4))
        end
        if samples[2] then
            setRow(3, "k2=" .. tostring(samples[2][1]) .. " v2=" .. brief(samples[2][2], 4))
        end

        -- 用每日第一件去匹配
        local dailyName
        local okD, daily = pcall(Crystals.GetDailyFurniture)
        if okD and type(daily) == "table" and daily[1] then dailyName = daily[1] end
        setRow(4, "每日首件=" .. tostring(dailyName))

        if dailyName then
            -- 三种匹配：键、Id 字段、Name 字段
            if tiers[dailyName] ~= nil then
                matchedTier, matchedName = tiers[dailyName], dailyName
            else
                for k, v in pairs(tiers) do
                    if type(v) == "table" then
                        if v.Id == dailyName or v.Name == dailyName or v.ID == dailyName then
                            matchedTier, matchedName = v, dailyName
                            break
                        end
                    end
                end
            end
        end

        if matchedTier then
            setRow(5, "✓ 匹配到 " .. tostring(matchedName) .. " " .. brief(matchedTier, 4))
        else
            setRow(5, "✗ 未匹配（可能 tier 里没有名字字段）")
        end

        local ppt = Crystals.PromptPurchaseForTier
        local u4
        if type(ppt) == "function" then
            if type(getupvalues) == "function" then
                local okU, list = pcall(getupvalues, ppt)
                if okU and type(list) == "table" then u4 = list[4] end
            elseif type(debug) == "table" and debug.getupvalue then
                u4 = select(2, debug.getupvalue(ppt, 4))
            end
        end
        if u4 ~= nil then
            local name
            if typeof(u4) == "Instance" then name = u4:GetFullName() else name = tostring(u4) end
            setRow(6, "PPT u4=" .. tostring(name):sub(1, 60))
        else
            setRow(6, "PPT u4 读取失败")
        end
    end)

    button("买", 1, Color3.fromRGB(200, 60, 120), function()
        if not Crystals then setRow(7, "Crystals 未加载"); return end
        if not matchedTier then setRow(7, "先点解析"); return end
        setRow(7, "购买 " .. tostring(matchedName) .. " …")
        local ok, err = pcall(function() return Crystals.PromptPurchaseForTier(matchedTier) end)
        setRow(7, ok and "✓ 已调用（看是否扣币）" or ("✗ " .. tostring(err):sub(1, 55)))
    end)

    button("关闭", 2, Color3.fromRGB(70, 70, 80), function()
        if gui then gui:Destroy() end
    end)
end

local ok, err = pcall(buildUI)
if not ok then print("[家具4] 面板失败: " .. tostring(err)) end
