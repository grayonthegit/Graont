-- np_probe.lua — 新副本侦察面板（只读，手机屏幕显示，无任何底层函数替换）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local done = false
pcall(function()
    if LP and LP:FindFirstChild("PlayerGui") then
        for _, g in ipairs(LP.PlayerGui:GetChildren()) do
            if g.Name == "NPProbeGui" then g:Destroy() end
        end
    end
end)
local sg = Instance.new("ScreenGui")
sg.Name = "NPProbeGui"
sg.ResetOnSpawn = false
pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not sg.Parent then sg.Parent = LP:WaitForChild("PlayerGui") end

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 356, 0, 436)
panel.Position = UDim2.new(0, 8, 0, 70)
panel.BackgroundColor3 = Color3.fromRGB(22, 15, 36)
panel.BorderSizePixel = 0
panel.Parent = sg
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 24)
title.Position = UDim2.new(0, 10, 0, 6)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(255, 225, 250)
title.TextSize = 14
title.Font = Enum.Font.Code
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "副本侦察（只读）"
title.Parent = panel

local body = Instance.new("TextLabel")
body.Size = UDim2.new(1, -20, 1, -74)
body.Position = UDim2.new(0, 10, 0, 32)
body.BackgroundTransparency = 1
body.TextColor3 = Color3.fromRGB(235, 232, 248)
body.TextSize = 12
body.Font = Enum.Font.Code
body.TextWrapped = true
body.TextXAlignment = Enum.TextXAlignment.Left
body.TextYAlignment = Enum.TextYAlignment.Top
body.Text = ""
body.Parent = panel

local function makeBtn(text, x)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 62, 0, 28)
    b.Position = UDim2.new(0, x, 1, -36)
    b.BackgroundColor3 = Color3.fromRGB(68, 44, 110)
    b.BorderSizePixel = 0
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.TextSize = 13
    b.Font = Enum.Font.Code
    b.Text = text
    b.Parent = panel
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = b
    return b
end
local btnPrev = makeBtn("◀", 10)
local btnNext = makeBtn("▶", 76)
local btnScan = makeBtn("刷新", 142)
local btnMon = makeBtn("监控", 208)
local btnClose = makeBtn("关闭", 274)

local pages = {}
local page = 1
local lines = {}
local monBlock = {}

local function wrapLine(s, width)
    s = tostring(s)
    width = width or 44
    if #s <= width then return s end
    local out = {}
    local i = 1
    while i <= #s do
        out[#out + 1] = s:sub(i, i + width - 1)
        i = i + width
    end
    return table.concat(out, "\n")
end

local function add(text)
    lines[#lines + 1] = wrapLine(text, 44)
end

local function brief(v, depth)
    depth = depth or 0
    if type(v) == "table" and depth < 2 then
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n = n + 1
            if n > 6 then parts[#parts + 1] = "..." break end
            if type(val) == "Instance" then
                parts[#parts + 1] = tostring(k) .. "=Inst(" .. val.Name .. ")"
            elseif type(val) == "table" then
                parts[#parts + 1] = tostring(k) .. "=" .. brief(val, depth + 1)
            else
                parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    if type(v) == "Instance" then return "Inst(" .. v.Name .. ")" end
    local s = tostring(v)
    if #s > 36 then s = s:sub(1, 34) .. ".." end
    return s
end

local KEYWORDS = {
    "reindeer", "sleigh", "present", "gift", "klaus", "santa", "north", "pole",
    "winter", "fall", "ride", "mount", "throw", "aim", "target", "circle",
    "ring", "marker", "portal", "trigger", "gate", "door", "shield", "ice",
    "snow", "boss", "start", "wave", "event"
}

local function hasKeyword(name)
    local low = tostring(name):lower()
    for _, k in ipairs(KEYWORDS) do
        if low:find(k, 1, true) then return true end
    end
    return false
end

local function relPath(inst, stopAt)
    local parts = {}
    local cur = inst
    while cur and cur ~= stopAt and cur ~= WS and #parts < 4 do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    return table.concat(parts, "/")
end

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    if ok then return res end
    return fallback
end

local function collectAttrs(inst)
    local attrs = safe(function() return inst:GetAttributes() end, nil)
    if type(attrs) ~= "table" then return nil end
    local keys = {}
    for k in pairs(attrs) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    local out = {}
    for _, k in ipairs(keys) do
        local v = attrs[k]
        out[#out + 1] = k .. "=" .. (type(v) == "string" and v or tostring(v))
    end
    return table.concat(out, " ")
end

local function scan()
    lines = {}

    -- 1) 基本信息
    add("【基本】")
    add("PlaceId=" .. tostring(game.PlaceId) .. " MissionId=" .. tostring(WS:GetAttribute("MissionId"))
        .. " Cleared=" .. tostring(WS:GetAttribute("MissionCleared")))
    local wsAttrs = collectAttrs(WS)
    add("WS属性: " .. (wsAttrs and (#wsAttrs > 0 and wsAttrs or "无") or "不可读"))
    local partyText = "PartyData: "
    local okParty, partyData = pcall(function()
        local rem = RS:FindFirstChild("Remotes")
        local rf = rem and rem:FindFirstChild("Party_GetPartyData")
        if rf then return rf:InvokeServer() end
    end)
    if okParty and partyData ~= nil then
        partyText = partyText .. brief(partyData)
        if type(partyData) == "table" then
            local extra = {}
            for k, v in pairs(partyData) do
                if type(v) == "Instance" and v:IsA("ValueBase") then
                    extra[#extra + 1] = tostring(k) .. "=" .. tostring(v.Value)
                end
            end
            if #extra > 0 then partyText = partyText .. " | " .. table.concat(extra, " ") end
        end
    else
        partyText = partyText .. "失败(" .. tostring(partyData):sub(1, 40) .. ")"
    end
    add(partyText)
    add("角色属性: " .. tostring(collectAttrs(LP) or "无"))
    local char = LP.Character
    if char then add("角色实例属性: " .. tostring(collectAttrs(char) or "无")) end

    -- 2) 结构
    add("【结构】")
    local wsNames = {}
    for _, c in ipairs(WS:GetChildren()) do wsNames[#wsNames + 1] = c.Name end
    add("WS顶层(" .. #wsNames .. "): " .. table.concat(wsNames, ","))
    local mo = WS:FindFirstChild("MissionObjects")
    if mo then
        local moNames = {}
        for _, c in ipairs(mo:GetChildren()) do moNames[#moNames + 1] = c.Name end
        add("MissionObjects(" .. #moNames .. "): " .. table.concat(moNames, ","))
    else
        add("MissionObjects: 不存在")
    end

    -- 3) 怪物
    add("【怪物】")
    local mobs = WS:FindFirstChild("Mobs")
    if mobs then
        local names = {}
        for _, c in ipairs(mobs:GetChildren()) do names[#names + 1] = c.Name end
        add("Mobs(" .. #names .. "): " .. table.concat(names, ","))
    else
        add("Mobs: 不存在")
    end

    -- 4) Workspace 关键词对象（含 Reindeer / Present 等）
    add("【场景关键词对象】")
    local found, foundSet = {}, {}
    local scanned = 0
    for _, d in ipairs(WS:GetDescendants()) do
        scanned = scanned + 1
        if scanned > 6000 then break end
        local okName, nm = pcall(function() return d.Name end)
        if okName and hasKeyword(nm) then
            local p = relPath(d, WS)
            if not foundSet[p] then
                foundSet[p] = true
                local extra = ""
                if d:IsA("BasePart") then
                    local pos = d.Position
                    extra = string.format(" @%.0f,%.0f,%.0f", pos.X, pos.Y, pos.Z)
                end
                local attrs = collectAttrs(d)
                if attrs and #attrs > 0 then extra = extra .. " [" .. attrs:sub(1, 40) .. "]" end
                found[#found + 1] = p .. " (" .. d.ClassName .. ")" .. extra
            end
        end
    end
    add("匹配 " .. #found .. " 个（扫描 " .. scanned .. " 个实例）")
    for i = 1, math.min(#found, 36) do add("  " .. found[i]) end

    -- 5) 场景里的提示文字（BillboardGui 等）
    add("【场景文字】")
    local texts = {}
    local textHits = {"reindeer", "present", "klaus", "ride", "throw", "click", "tap", "aim", "align", "circle"}
    local scanned2 = 0
    for _, d in ipairs(WS:GetDescendants()) do
        scanned2 = scanned2 + 1
        if scanned2 > 6000 then break end
        if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("BillboardGui") then
            local txt = ""
            if d:IsA("TextLabel") or d:IsA("TextButton") then txt = tostring(d.Text) end
            local low = (tostring(d.Name) .. " " .. txt):lower()
            local hit = false
            for _, k in ipairs(textHits) do
                if low:find(k, 1, true) then hit = true break end
            end
            if hit then
                texts[#texts + 1] = relPath(d, WS) .. " [" .. d.ClassName .. "] \"" .. txt:sub(1, 32) .. "\""
            end
        end
    end
    add("命中 " .. #texts .. " 条")
    for i = 1, math.min(#texts, 16) do add("  " .. texts[i]) end

    -- 6) Remotes
    add("【Remotes】")
    local rem = RS:FindFirstChild("Remotes")
    if rem then
        local hits, total = {}, 0
        for _, c in ipairs(rem:GetChildren()) do
            total = total + 1
            local low = c.Name:lower()
            local hit = hasKeyword(low)
            if not hit then
                for _, k in ipairs({"mob_eventboss", "eventboss", "santa", "klaus", "winter", "reindeer", "present", "sleigh", "throw", "mount", "ride"}) do
                    if low:find(k, 1, true) then hit = true break end
                end
            end
            if hit then hits[#hits + 1] = c.Name .. ":" .. c.ClassName:sub(1, 1) end
        end
        add("总数=" .. total .. " 命中=" .. #hits)
        for i = 1, #hits do add("  " .. hits[i]) end
    end

    -- 7) Client / MissionScripts
    add("【Client 模块】")
    local client = RS:FindFirstChild("Client")
    if client then
        local names = {}
        for _, c in ipairs(client:GetChildren()) do names[#names + 1] = c.Name end
        add("Client(" .. #names .. "): " .. table.concat(names, ","))
    end
    local ms = RS:FindFirstChild("MissionScripts")
    if ms then
        local names = {}
        for _, c in ipairs(ms:GetChildren()) do names[#names + 1] = c.Name .. ":" .. c.ClassName end
        add("MissionScripts: " .. table.concat(names, ","))
    end

    -- 8) UI
    add("【UI】")
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        local top = {}
        for _, c in ipairs(pg:GetChildren()) do top[#top + 1] = c.Name end
        add("PlayerGui(" .. #top .. "): " .. table.concat(top, ","))
        local uiHits = {}
        local uiKW = {"reindeer", "present", "gift", "klaus", "santa", "ride", "throw", "aim", "align", "circle", "ring", "target", "timer", "bar", "meter", "qte", "skill"}
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("TextLabel") or d:IsA("ImageLabel") then
                local txt = ""
                pcall(function()
                    if d:IsA("TextLabel") or d:IsA("TextButton") then txt = d.Text end
                end)
                local low = (d.Name .. " " .. txt):lower()
                local hit = false
                for _, k in ipairs(uiKW) do
                    if low:find(k, 1, true) then hit = true break end
                end
                if hit then
                    local vis = ""
                    pcall(function() vis = d.Visible and "" or "(隐藏)" end)
                    uiHits[#uiHits + 1] = relPath(d, pg) .. " [" .. d.ClassName:gsub("Text", "T"):gsub("Image", "I") .. "]" .. vis .. " \"" .. tostring(txt):sub(1, 24) .. "\""
                end
            end
        end
        add("UI关键词命中 " .. #uiHits)
        for i = 1, math.min(#uiHits, 20) do add("  " .. uiHits[i]) end
        -- 旋转/移动中的界面元素（对齐圈可能靠 Rotation 或 Position 变化）
        local rots = {}
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiObject") and d.Visible then
                local r = 0
                pcall(function() r = d.Rotation end)
                if math.abs(r) > 0.1 then
                    rots[#rots + 1] = relPath(d, pg) .. " rot=" .. string.format("%.1f", r) .. " pos=" .. tostring(math.floor(d.AbsolutePosition.X)) .. "," .. tostring(math.floor(d.AbsolutePosition.Y))
                end
            end
        end
        add("旋转中的UI " .. #rots)
        for i = 1, math.min(#rots, 12) do add("  " .. rots[i]) end
    end
end

local function render()
    pages = {}
    local per = 17
    local cur = {}
    local combined = {}
    for _, l in ipairs(monBlock or {}) do combined[#combined + 1] = l end
    for _, l in ipairs(lines) do combined[#combined + 1] = l end
    for _, l in ipairs(combined) do
        local count = 1
        for _ in l:gmatch("\n") do count = count + 1 end
        if #cur + count > per and #cur > 0 then
            pages[#pages + 1] = table.concat(cur, "\n")
            cur = {}
        end
        cur[#cur + 1] = l
    end
    if #cur > 0 then pages[#pages + 1] = table.concat(cur, "\n") end
    if #pages == 0 then pages[1] = "无内容" end
    if page > #pages then page = #pages end
    if page < 1 then page = 1 end
    body.Text = pages[page] or ""
    title.Text = "副本侦察（只读）  " .. page .. "/" .. #pages
end

local function rescan()
    local ok, err = pcall(scan)
    if not ok then
        add("扫描出错: " .. tostring(err))
    end
    render()
end

btnPrev.MouseButton1Click:Connect(function()
    page = page - 1
    render()
end)
btnNext.MouseButton1Click:Connect(function()
    page = page + 1
    render()
end)
btnScan.MouseButton1Click:Connect(function()
    rescan()
end)
btnClose.MouseButton1Click:Connect(function()
    done = true
    if sg then sg:Destroy() end
end)

-- 监控：定时对比属性/对象变化，记录到单独一段
local monRunning = false
local monLog = {}
local monStart = os.clock()

local function signature()
    local sig = {}
    local wsAttrs = collectAttrs(WS)
    sig[#sig + 1] = "ws:" .. tostring(wsAttrs)
    local char = LP.Character
    sig[#sig + 1] = "char:" .. tostring(char and collectAttrs(char) or "")
    sig[#sig + 1] = "plr:" .. tostring(collectAttrs(LP) or "")
    local names = {}
    local seen = {}
    local n = 0
    for _, d in ipairs(WS:GetDescendants()) do
        n = n + 1
        if n > 6000 then break end
        local nm = safe(function() return d.Name end, "")
        local low = tostring(nm):lower()
        local key = nil
        for _, k in ipairs({"reindeer", "present", "sleigh", "klaus", "santa", "throw", "ride", "mount", "aim", "circle", "target"}) do
            if low:find(k, 1, true) then key = nm break end
        end
        if key and not seen[key] then
            seen[key] = true
            names[#names + 1] = key
        end
    end
    table.sort(names)
    sig[#sig + 1] = "obj:" .. table.concat(names, ",")
    local pg = LP:FindFirstChild("PlayerGui")
    local guis = {}
    if pg then
        for _, c in ipairs(pg:GetChildren()) do guis[#guis + 1] = c.Name end
    end
    table.sort(guis)
    sig[#sig + 1] = "gui:" .. table.concat(guis, ",")
    return table.concat(sig, "|")
end

local lastSig = nil
local function monitorTick()
    if not monRunning or done then return end
    local ok, sig = pcall(signature)
    if ok then
        if lastSig and sig ~= lastSig then
            -- 找出差异片段
            local oldParts, newParts = {}, {}
            for part in string.gmatch(lastSig, "[^|]+") do oldParts[#oldParts + 1] = part end
            for part in string.gmatch(sig, "[^|]+") do newParts[#newParts + 1] = part end
            for i = 1, math.max(#oldParts, #newParts) do
                if oldParts[i] ~= newParts[i] then
                    local label = tostring(newParts[i] or oldParts[i] or "?"):sub(1, 4)
                    local t = string.format("%.1fs", os.clock() - monStart)
                    monLog[#monLog + 1] = t .. " " .. label .. "-> " .. tostring(newParts[i] or ""):sub(1, 110)
                    if #monLog > 8 then table.remove(monLog, 1) end
                end
            end
            if #monLog > 0 then
                local block = {"【监控变化】"}
                for _, l in ipairs(monLog) do
                    block[#block + 1] = wrapLine("  " .. l, 44)
                end
                monBlock = block
                render()
            end
        end
        lastSig = sig
    end
end

btnMon.MouseButton1Click:Connect(function()
    monRunning = not monRunning
    if monRunning then
        monStart = os.clock()
        monLog = {}
        monBlock = {}
        lastSig = nil
        render()
        btnMon.Text = "停止"
        task.spawn(function()
            while monRunning and not done do
                pcall(monitorTick)
                task.wait(1.2)
            end
        end)
    else
        btnMon.Text = "监控"
    end
end)

rescan()
