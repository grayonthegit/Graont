-- Furniture Shop 测试面板 v2（手机可用；一次跑完给出全部答案）
-- 与 v1 的区别：
--   1) 同时尝试「点调用」和「冒号调用」，看哪个能拿到 tier
--   2) 打印 Crystals 模块导出的所有键与类型（也许 tier 表直接暴露出来）
--   3) 打印 PromptPurchaseForTier 的 upvalue 摘要
--   4) 解析成功后可用「买 PetBed」验证购买参数

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local lines = {}
local label, gui

local function push(s)
    lines[#lines + 1] = tostring(s)
    if #lines > 200 then table.remove(lines, 1) end
    print("[家具] " .. tostring(s))
    if label then label.Text = table.concat(lines, "\n") end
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

-- 取 Crystals 模块
local Crystals
do
    local shared = RS:FindFirstChild("Shared")
    local mod = shared and shared:FindFirstChild("Crystals")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then Crystals = res end
    end
end

local catalog = {}
local bestTier = nil         -- 解析成功的 tier
local bestName = nil
local resolveStyle = nil     -- "dot" / "colon" / "table"

-- 依次尝试多种取 tier 的方式
local function resolve(name)
    if not Crystals then return nil end

    -- 1) 点调用 + 名字
    local ok1, r1 = pcall(function() return Crystals.GetPurchaseTierById(name) end)
    if ok1 and r1 ~= nil then return r1, "dot" end

    -- 2) 冒号调用 + 名字
    local ok2, r2 = pcall(function() return Crystals:GetPurchaseTierById(name) end)
    if ok2 and r2 ~= nil then return r2, "colon" end

    -- 3) 模块里直接放着 tier 表
    for _, key in ipairs({ "Tiers", "PurchaseTiers", "FurnitureTiers", "Prices", "TierById" }) do
        local t = Crystals[key]
        if type(t) == "table" then
            local hit = t[name]
            if hit ~= nil then return hit, "table." .. key end
        end
    end

    return nil, nil
end

local function buildUI()
    gui = Instance.new("ScreenGui")
    gui.Name = "MoreLifeFurnitureTest2"
    gui.ResetOnSpawn = false
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 360, 0, 420)
    frame.Position = UDim2.new(0, 12, 0, 70)
    frame.BackgroundColor3 = Color3.fromRGB(28, 18, 42)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 26)
    title.BackgroundTransparency = 1
    title.Text = "家具商城 · 接口排查"
    title.TextColor3 = Color3.fromRGB(240, 235, 255)
    title.TextSize = 15
    title.Parent = frame

    local scroll = Instance.new("ScrollingFrame")
    scroll.Position = UDim2.fromOffset(8, 30)
    scroll.Size = UDim2.new(1, -16, 1, -100)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = frame

    label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 0)
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.BackgroundTransparency = 1
    label.Text = "点「开始解析」"
    label.TextColor3 = Color3.fromRGB(200, 195, 220)
    label.TextSize = 11
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.Font = Enum.Font.Code
    label.Parent = scroll

    local function button(text, x, color, onClick)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 108, 0, 30)
        b.Position = UDim2.fromOffset(8 + x * 116, 380)
        b.BackgroundColor3 = color
        b.Text = text
        b.TextColor3 = Color3.new(1, 1, 1)
        b.TextSize = 12
        b.BorderSizePixel = 0
        b.Parent = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        b.MouseButton1Click:Connect(onClick)
    end

    button("开始解析", 0, Color3.fromRGB(90, 70, 200), function()
        lines = {}
        push("=== 开始 ===")
        if not Crystals then push("✗ Crystals 未加载"); return end
        push("✓ Crystals 已加载")

        -- 模块导出的键
        local keys = {}
        for k, v in pairs(Crystals) do
            keys[#keys + 1] = tostring(k) .. ":" .. typeOf(v)
        end
        table.sort(keys)
        push("导出键: " .. table.concat(keys, ", "))
        push("")

        -- 全目录
        local gdf = Crystals.GetDailyFurniture
        if type(gdf) == "function" then
            local uvs = upvaluesOf(gdf)
            if type(uvs[7]) == "table" then
                for _, n in ipairs(uvs[7]) do catalog[#catalog + 1] = n end
                push("全目录: " .. #catalog .. " 件")
            end
            local okD, daily = pcall(gdf)
            if okD and type(daily) == "table" then
                local shown = {}
                for k, v in pairs(daily) do shown[#shown + 1] = tostring(k) .. "=" .. tostring(v) end
                push("每日池: " .. table.concat(shown, ", "))
            end
        end
        push("")

        -- 用第一件做样本，试三种调用
        local sample = catalog[1] or "PetBed"
        push("样本: " .. sample)

        local okDot, rDot = pcall(function() return Crystals.GetPurchaseTierById(sample) end)
        push("  点调用: ok=" .. tostring(okDot) .. " 值=" .. tostring(rDot))

        local okCol, rCol = pcall(function() return Crystals:GetPurchaseTierById(sample) end)
        push("  冒号调用: ok=" .. tostring(okCol) .. " 值=" .. tostring(rCol))

        local tier, style = resolve(sample)
        if tier ~= nil then
            bestTier = tier
            bestName = sample
            resolveStyle = style
            push("  ✓ 解析成功，方式=" .. tostring(style) .. "，类型=" .. typeOf(tier))
            if type(tier) == "table" then
                local parts = {}
                for k, v in pairs(tier) do
                    if type(v) ~= "table" and type(v) ~= "function" then
                        parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
                        if #parts >= 10 then break end
                    end
                end
                push("  tier{" .. table.concat(parts, ", ") .. "}")
            end
        else
            push("  ✗ 三种方式都没拿到 tier")
        end
        push("")

        -- PromptPurchaseForTier 的 upvalue 摘要
        local ppt = Crystals.PromptPurchaseForTier
        if type(ppt) == "function" then
            local uvs = upvaluesOf(ppt)
            local brief = {}
            for i = 1, math.min(#uvs, 12) do
                brief[#brief + 1] = i .. ":" .. typeOf(uvs[i])
            end
            push("PPT upvalues: " .. table.concat(brief, " "))
        else
            push("PPT 不是函数")
        end

        push("=== 完成 ===")
    end)

    button("买 PetBed", 1, Color3.fromRGB(200, 60, 120), function()
        if not Crystals then push("✗ Crystals 未加载"); return end
        local tier = bestTier
        local name = bestName
        if not tier then
            push("先点「开始解析」")
            return
        end
        push("购买 " .. tostring(name) .. " …")
        local ok, err = pcall(function()
            if resolveStyle == "colon" then
                return Crystals:PromptPurchaseForTier(tier)
            end
            return Crystals.PromptPurchaseForTier(tier)
        end)
        push(ok and "✓ 调用未报错（看游戏是否扣币）" or ("✗ " .. tostring(err):sub(1, 70)))
    end)

    button("关闭", 2, Color3.fromRGB(70, 70, 80), function()
        if gui then gui:Destroy() end
    end)
end

local ok, err = pcall(buildUI)
if not ok then
    print("[家具] 面板创建失败: " .. tostring(err))
end
