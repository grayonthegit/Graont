-- 家具接口排查 v3：固定 7 行，不滚动，出错直接显示在面板上
-- 手机友好：所有结果一屏可见

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local rows = {}
local gui

local function setRow(i, text)
    local lbl = rows[i]
    if lbl then lbl.Text = tostring(text) end
    print("[家具] " .. tostring(text))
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

local Crystals
do
    local shared = RS:FindFirstChild("Shared")
    local mod = shared and shared:FindFirstChild("Crystals")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then Crystals = res end
    end
end

local function buildUI()
    gui = Instance.new("ScreenGui")
    gui.Name = "MoreLifeFurnitureV3"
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
    title.Text = "家具接口 v3"
    title.TextColor3 = Color3.fromRGB(240, 235, 255)
    title.TextSize = 14
    title.Parent = frame

    -- 固定 7 行
    for i = 1, 7 do
        local row = Instance.new("TextLabel")
        row.Position = UDim2.fromOffset(8, 22 + (i - 1) * 24)
        row.Size = UDim2.new(1, -16, 0, 22)
        row.BackgroundTransparency = 1
        row.Text = "-"
        row.TextColor3 = Color3.fromRGB(205, 200, 225)
        row.TextSize = 11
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
            if not ok then setRow(7, "ERR: " .. tostring(err):sub(1, 70)) end
        end)
    end

    local sample
    local bestTier, bestStyle

    button("解析", 0, Color3.fromRGB(90, 70, 200), function()
        for i = 1, 7 do setRow(i, "-") end

        if not Crystals then setRow(1, "✗ Crystals 未加载"); return end
        setRow(1, "✓ Crystals 已加载")

        -- 每日池第一件做样本
        local okD, daily = pcall(Crystals.GetDailyFurniture)
        if okD and type(daily) == "table" and daily[1] then
            sample = daily[1]
        else
            sample = "PetBed"
        end
        setRow(2, "样本: " .. tostring(sample))

        local okDot, rDot = pcall(function() return Crystals.GetPurchaseTierById(sample) end)
        setRow(3, "点调用: ok=" .. tostring(okDot) .. " 值=" .. typeOf(rDot))

        local okCol, rCol = pcall(function() return Crystals:GetPurchaseTierById(sample) end)
        setRow(4, "冒号调用: ok=" .. tostring(okCol) .. " 值=" .. typeOf(rCol))

        if okCol and rCol ~= nil then
            bestTier, bestStyle = rCol, "colon"
        elseif okDot and rDot ~= nil then
            bestTier, bestStyle = rDot, "dot"
        end

        if bestTier == nil then
            setRow(5, "两种都拿不到 tier")
            -- 再试 GetPurchaseTiers
            local okPt, pt = pcall(function() return Crystals.GetPurchaseTiers() end)
            setRow(6, "GetPurchaseTiers(): ok=" .. tostring(okPt) .. " 值=" .. typeOf(pt))
        else
            setRow(5, "✓ tier=" .. typeOf(bestTier) .. " (" .. bestStyle .. ")")
            if type(bestTier) == "table" then
                local parts = {}
                for k, v in pairs(bestTier) do
                    if type(v) ~= "table" and type(v) ~= "function" then
                        parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
                        if #parts >= 5 then break end
                    end
                end
                setRow(6, "{" .. table.concat(parts, ",") .. "}")
            end
        end

        local ppt = Crystals.PromptPurchaseForTier
        if type(ppt) == "function" then
            local uvs = upvaluesOf(ppt)
            local brief = {}
            for i = 1, math.min(#uvs, 6) do brief[#brief + 1] = i .. ":" .. typeOf(uvs[i]) end
            setRow(7, "PPT: " .. table.concat(brief, " "))
        end
    end)

    button("买", 1, Color3.fromRGB(200, 60, 120), function()
        if not Crystals or not bestTier then
            setRow(7, "先点「解析」")
            return
        end
        setRow(7, "购买 " .. tostring(sample) .. " …")
        local ok, err = pcall(function()
            if bestStyle == "colon" then
                return Crystals:PromptPurchaseForTier(bestTier)
            end
            return Crystals.PromptPurchaseForTier(bestTier)
        end)
        setRow(7, ok and "✓ 已调用（看是否扣币）" or ("✗ " .. tostring(err):sub(1, 60)))
    end)

    button("关闭", 2, Color3.fromRGB(70, 70, 80), function()
        if gui then gui:Destroy() end
    end)
end

local ok, err = pcall(buildUI)
if not ok then print("[家具] 面板失败: " .. tostring(err)) end
