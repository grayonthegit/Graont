-- Furniture Shop 测试面板（手机可用：屏幕上点按钮，不依赖剪贴板/文件）
--
-- 用法：
--   1) 运行本文件，屏幕上会出现一个小面板
--   2) 点「解析目录」→ 看能不能拿到 21 件 + 每件的 tier
--   3) 点「买 PetBed」→ 只买这一件，确认是不是扣金币/水晶、没有 Robux 窗口
--   4) 结果同时打印在执行器控制台
--
-- 只做两件事：解析 + 单件购买。不会批量、不会循环花钱。

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local lines = {}
local ui, label

local function push(s)
    local line = tostring(s)
    lines[#lines + 1] = line
    if #lines > 24 then table.remove(lines, 1) end
    print("[家具] " .. line)
    if label then label.Text = table.concat(lines, "\n") end
end

-- ===== 取 upvalue（手机执行器也支持）=====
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

-- ===== 加载 Purchases（= ReplicatedStorage.Shared.Crystals）=====
local Crystals
do
    local shared = RS:FindFirstChild("Shared")
    if shared then
        local mod = shared:FindFirstChild("Crystals")
        if mod then
            local ok, res = pcall(require, mod)
            if ok and type(res) == "table" then Crystals = res end
        end
    end
end

local catalog = {}          -- 21 件全目录
local resolved = {}         -- name -> tier

local function buildUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "MoreLifeFurnitureTest"
    gui.ResetOnSpawn = false
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(320, 300)
    frame.Position = UDim2.new(0, 20, 0, 100)
    frame.BackgroundColor3 = Color3.fromRGB(30, 20, 45)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 26)
    title.BackgroundTransparency = 1
    title.Text = "家具商城 测试"
    title.TextColor3 = Color3.fromRGB(240, 235, 255)
    title.TextSize = 15
    title.Font = Enum.Font.GothamMedium
    title.Parent = frame

    label = Instance.new("TextLabel")
    label.Position = UDim2.fromOffset(8, 28)
    label.Size = UDim2.new(1, -16, 1, -100)
    label.BackgroundTransparency = 1
    label.Text = "点上面的「解析目录」开始"
    label.TextColor3 = Color3.fromRGB(200, 195, 220)
    label.TextSize = 11
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.Font = Enum.Font.Code
    label.Parent = frame

    local function makeButton(text, y, color, onClick)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 96, 0, 28)
        btn.Position = UDim2.fromOffset(8 + y * 104, 268)
        btn.BackgroundColor3 = color
        btn.Text = text
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.TextSize = 12
        btn.Font = Enum.Font.GothamMedium
        btn.BorderSizePixel = 0
        btn.Parent = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn
        btn.MouseButton1Click:Connect(onClick)
        return btn
    end

    makeButton("解析目录", 0, Color3.fromRGB(90, 70, 200), function()
        lines = {}
        push("开始解析…")
        if not Crystals then push("✗ 加载 Crystals 失败"); return end
        push("✓ Crystals 已加载")

        local fn = Crystals.GetDailyFurniture
        if type(fn) ~= "function" then push("✗ 没有 GetDailyFurniture"); return end

        local daily = select(2, pcall(fn))
        if type(daily) == "table" then
            local n = 0
            for _ in pairs(daily) do n = n + 1 end
            push("每日池: " .. n .. " 件")
        else
            push("每日池读取失败")
        end

        local uvs = upvaluesOf(fn)
        local list = uvs[7]
        if type(list) == "table" then
            for _, name in ipairs(list) do catalog[#catalog + 1] = name end
            push("全目录: " .. #catalog .. " 件")
        else
            push("✗ upvalue[7] 不是表，拿不到全目录")
        end

        local okCount, failCount = 0, 0
        for _, name in ipairs(catalog) do
            local okTier, tier = pcall(function() return Crystals.GetPurchaseTierById(name) end)
            if okTier and tier ~= nil then
                resolved[name] = tier
                okCount = okCount + 1
            else
                failCount = failCount + 1
                if failCount <= 3 then push("  ✗ " .. name .. " 无 tier") end
            end
        end
        push("tier 解析: 成功 " .. okCount .. " / 失败 " .. failCount)

        for name, tier in pairs(resolved) do
            push("样本 tier[" .. name .. "] = " .. tostring(type(tier)))
            if type(tier) == "table" then
                local parts = {}
                for k, v in pairs(tier) do
                    if type(v) ~= "table" and type(v) ~= "function" then
                        parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
                        if #parts >= 8 then break end
                    end
                end
                push("  {" .. table.concat(parts, ", ") .. "}")
            end
            break
        end
    end)

    makeButton("买 PetBed", 1, Color3.fromRGB(200, 60, 120), function()
        if not Crystals then push("✗ Crystals 未加载"); return end
        local name = "PetBed"
        local tier = resolved[name]
        if not tier then
            push("先点「解析目录」，或 " .. name .. " 没有 tier")
            return
        end
        push("尝试购买 " .. name .. " …")
        local ok, err = pcall(function() Crystals.PromptPurchaseForTier(tier) end)
        push(ok and "✓ 调用成功（看游戏里是否扣币）" or ("✗ " .. tostring(err):sub(1, 60)))
    end)

    makeButton("关闭", 2, Color3.fromRGB(70, 70, 80), function()
        gui:Destroy()
    end)
end

local ok, err = pcall(buildUI)
if not ok then
    print("[家具] 面板创建失败: " .. tostring(err))
    print("[家具] Crystals 加载: " .. tostring(Crystals ~= nil))
end
