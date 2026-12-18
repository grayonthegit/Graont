-- np_probe2.lua - read-only dungeon recon panel for mobile
-- Shows the panel first, then scans in small yielded steps.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local sg = Instance.new("ScreenGui")
sg.Name = "NPProbeGui"
sg.ResetOnSpawn = false
pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not sg.Parent then
    local ok, pg = pcall(function() return LP:WaitForChild("PlayerGui", 5) end)
    if ok and pg then sg.Parent = pg end
end

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 356, 0, 436)
panel.Position = UDim2.new(0, 8, 0, 60)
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
title.Text = "PROBE loading..."
title.Parent = panel

local body = Instance.new("TextLabel")
body.Size = UDim2.new(1, -20, 1, -76)
body.Position = UDim2.new(0, 10, 0, 32)
body.BackgroundTransparency = 1
body.TextColor3 = Color3.fromRGB(235, 232, 248)
body.TextSize = 12
body.Font = Enum.Font.Code
body.TextWrapped = true
body.TextXAlignment = Enum.TextXAlignment.Left
body.TextYAlignment = Enum.TextYAlignment.Top
body.Text = "starting..."
body.Parent = panel

local function makeBtn(text, x, w)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w or 62, 0, 28)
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
local btnPrev = makeBtn("<", 10, 40)
local btnNext = makeBtn(">", 54, 40)
local btnScan = makeBtn("REFRESH", 100, 88)
local btnMon = makeBtn("MON", 192, 60)
local btnClose = makeBtn("X", 282, 50)

local pages = {}
local page = 1
local lines = {}
local monBlock = {}
local closed = false

local function wrapLine(s, width)
    s = tostring(s)
    width = width or 46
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
    lines[#lines + 1] = wrapLine(text, 46)
end

local function render()
    pages = {}
    local per = 16
    local cur = {}
    local combined = {}
    for i = 1, #monBlock do combined[#combined + 1] = monBlock[i] end
    for i = 1, #lines do combined[#combined + 1] = lines[i] end
    for i = 1, #combined do
        local l = combined[i]
        local count = 1
        for _ in l:gmatch("\n") do count = count + 1 end
        if #cur + count > per and #cur > 0 then
            pages[#pages + 1] = table.concat(cur, "\n")
            cur = {}
        end
        cur[#cur + 1] = l
    end
    if #cur > 0 then pages[#pages + 1] = table.concat(cur, "\n") end
    if #pages == 0 then pages[1] = "(empty)" end
    if page > #pages then page = #pages end
    if page < 1 then page = 1 end
    body.Text = pages[page] or ""
    title.Text = "PROBE read-only  " .. page .. "/" .. #pages
end

local function brief(v)
    if type(v) == "Instance" then return "Inst(" .. v.Name .. ")" end
    if type(v) == "table" then
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n = n + 1
            if n > 6 then parts[#parts + 1] = "..." break end
            if type(val) == "Instance" then
                if val:IsA("ValueBase") then
                    parts[#parts + 1] = tostring(k) .. "=" .. tostring(val.Value)
                else
                    parts[#parts + 1] = tostring(k) .. "=Inst(" .. val.Name .. ")"
                end
            else
                parts[#parts + 1] = tostring(k) .. "=" .. tostring(val)
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    local s = tostring(v)
    if #s > 40 then s = s:sub(1, 38) .. ".." end
    return s
end

local function collectAttrs(inst)
    local ok, attrs = pcall(function() return inst:GetAttributes() end)
    if not ok or type(attrs) ~= "table" then return nil end
    local keys = {}
    for k in pairs(attrs) do keys[#keys + 1] = tostring(k) end
    if #keys == 0 then return nil end
    table.sort(keys)
    local out = {}
    for i = 1, #keys do
        local k = keys[i]
        out[i] = k .. "=" .. tostring(attrs[k])
    end
    return table.concat(out, " ")
end

local KEYWORDS = {
    "reindeer", "sleigh", "present", "gift", "klaus", "santa", "north", "pole",
    "winter", "fall", "ride", "mount", "throw", "aim", "target", "circle",
    "ring", "marker", "portal", "trigger", "gate", "shield", "ice", "snow",
    "boss", "wave", "event"
}
local function hasKeyword(name)
    local low = tostring(name):lower()
    for i = 1, #KEYWORDS do
        if low:find(KEYWORDS[i], 1, true) then return true end
    end
    return false
end

local function relPath(inst, stopAt, maxDepth)
    local parts = {}
    local cur = inst
    local n = 0
    while cur and cur ~= stopAt and cur ~= WS and n < (maxDepth or 4) do
        parts[#parts + 1] = cur.Name
        cur = cur.Parent
        n = n + 1
    end
    local out = {}
    for i = #parts, 1, -1 do out[#out + 1] = parts[i] end
    return table.concat(out, "/")
end

-- small BFS, yields every 120 visited nodes
local function walk(root, budget, visit)
    local queue = { root }
    local head = 1
    local visited = 0
    local lastYield = 0
    while head <= #queue and visited < budget and not closed do
        local inst = queue[head]
        head = head + 1
        local ok, kids = pcall(function() return inst:GetChildren() end)
        if ok and kids then
            for i = 1, #kids do
                local ch = kids[i]
                visited = visited + 1
                if visit(ch) == false then return visited end
                queue[#queue + 1] = ch
            end
        end
        if visited - lastYield >= 120 then
            lastYield = visited
            task.wait()
        end
    end
    return visited
end

local function sectionBasic()
    add("【BASIC】")
    add("PlaceId=" .. tostring(game.PlaceId) .. " MissionId=" .. tostring(WS:GetAttribute("MissionId"))
        .. " Cleared=" .. tostring(WS:GetAttribute("MissionCleared")))
    add("WS attrs: " .. tostring(collectAttrs(WS) or "none"))
    local okP, party = pcall(function()
        local rem = RS:FindFirstChild("Remotes")
        local rf = rem and rem:FindFirstChild("Party_GetPartyData")
        if rf then return rf:InvokeServer() end
    end)
    if okP and party ~= nil then
        add("Party: " .. brief(party))
    else
        add("Party: fail " .. tostring(party):sub(1, 40))
    end
    add("Player attrs: " .. tostring(collectAttrs(LP) or "none"))
    local char = LP.Character
    if char then add("Char attrs: " .. tostring(collectAttrs(char) or "none")) end

    local top = {}
    for _, c in ipairs(WS:GetChildren()) do top[#top + 1] = c.Name end
    add("WS top(" .. #top .. "): " .. table.concat(top, ","))
    local mo = WS:FindFirstChild("MissionObjects")
    if mo then
        local names = {}
        for _, c in ipairs(mo:GetChildren()) do names[#names + 1] = c.Name end
        add("MissionObjects(" .. #names .. "): " .. table.concat(names, ","))
    else
        add("MissionObjects: none")
    end
    local mobs = WS:FindFirstChild("Mobs")
    if mobs then
        local names = {}
        for _, c in ipairs(mobs:GetChildren()) do names[#names + 1] = c.Name end
        add("Mobs(" .. #names .. "): " .. table.concat(names, ","))
    else
        add("Mobs: none")
    end
end

local function sectionRemotes()
    add("【REMOTES】")
    local rem = RS:FindFirstChild("Remotes")
    if rem then
        local hits, total = {}, 0
        local extra = { "eventboss", "mob_eventsanta", "mob_eventboss", "wintersanta", "throwpresent", "reindeer", "sleigh", "present" }
        for _, c in ipairs(rem:GetChildren()) do
            total = total + 1
            local low = c.Name:lower()
            local hit = hasKeyword(low)
            if not hit then
                for i = 1, #extra do
                    if low:find(extra[i], 1, true) then hit = true break end
                end
            end
            if hit then hits[#hits + 1] = c.Name .. ":" .. c.ClassName:sub(1, 1) end
        end
        add("total=" .. total .. " hit=" .. #hits)
        for i = 1, math.min(#hits, 24) do add("  " .. hits[i]) end
    end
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
end

local function sectionScene()
    add("【SCENE KEYWORD OBJECTS】")
    local found, seen = {}, {}
    local scanned = 0
    local textHits = { "reindeer", "present", "klaus", "ride", "throw", "click", "tap", "aim", "align", "circle", "sleigh" }
    local texts = {}
    local function visit(d)
        scanned = scanned + 1
        local nm = d.Name
        if hasKeyword(nm) then
            local p = relPath(d, WS, 4)
            if not seen[p] then
                seen[p] = true
                local extra = ""
                if d:IsA("BasePart") then
                    local pos = d.Position
                    extra = string.format(" @%.0f,%.0f,%.0f", pos.X, pos.Y, pos.Z)
                end
                local a = collectAttrs(d)
                if a then extra = extra .. " [" .. a:sub(1, 32) .. "]" end
                found[#found + 1] = p .. " (" .. d.ClassName .. ")" .. extra
            end
        end
        if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("BillboardGui") then
            local txt = ""
            if d:IsA("TextLabel") or d:IsA("TextButton") then txt = tostring(d.Text) end
            local low = (nm .. " " .. txt):lower()
            for i = 1, #textHits do
                if low:find(textHits[i], 1, true) then
                    texts[#texts + 1] = relPath(d, WS, 4) .. " " .. d.ClassName .. " \"" .. txt:sub(1, 30) .. "\""
                    break
                end
            end
        end
    end
    walk(WS, 1400, visit)
    local mo = WS:FindFirstChild("MissionObjects")
    if mo then walk(mo, 700, visit) end
    local mobs = WS:FindFirstChild("Mobs")
    if mobs then walk(mobs, 350, visit) end
    add("scanned=" .. scanned .. " matched=" .. #found)
    for i = 1, math.min(#found, 42) do add("  " .. found[i]) end
    add("【SCENE TEXT】 hit=" .. #texts)
    for i = 1, math.min(#texts, 14) do add("  " .. texts[i]) end
end

local function sectionUI()
    add("【UI】")
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then add("PlayerGui nil") return end
    local top = {}
    for _, c in ipairs(pg:GetChildren()) do top[#top + 1] = c.Name end
    add("PlayerGui(" .. #top .. "): " .. table.concat(top, ","))

    local uiKW = { "reindeer", "present", "gift", "klaus", "santa", "ride", "throw", "aim", "align", "circle", "ring", "target", "timer", "meter", "qte", "skill", "sleigh" }
    local hits = {}
    local rots = {}
    local scanned = 0
    walk(pg, 800, function(d)
        scanned = scanned + 1
        if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("ImageLabel") or d:IsA("Frame") then
            local txt = ""
            if d:IsA("TextLabel") or d:IsA("TextButton") then pcall(function() txt = d.Text end) end
            local low = (d.Name .. " " .. txt):lower()
            for i = 1, #uiKW do
                if low:find(uiKW[i], 1, true) then
                    local vis = ""
                    if d:IsA("GuiObject") and not d.Visible then vis = "(H)" end
                    hits[#hits + 1] = relPath(d, pg, 3) .. " " .. d.ClassName .. vis .. " \"" .. tostring(txt):sub(1, 22) .. "\""
                    break
                end
            end
            if d:IsA("GuiObject") and d.Visible then
                local r = 0
                pcall(function() r = d.Rotation end)
                if math.abs(r) > 0.1 then
                    rots[#rots + 1] = relPath(d, pg, 3) .. " rot=" .. string.format("%.1f", r)
                end
            end
        end
    end)
    add("scanned=" .. scanned .. " uiHit=" .. #hits .. " rotating=" .. #rots)
    for i = 1, math.min(#hits, 22) do add("  " .. hits[i]) end
    for i = 1, math.min(#rots, 12) do add("  R " .. rots[i]) end
end

local scanning = false
local function rescan()
    if scanning then return end
    scanning = true
    lines = {}
    page = 1
    add("【STATUS】 scanning...")
    render()
    task.wait(0.1)
    local ok, err = pcall(function()
        lines = {}
        sectionBasic()
        render()
        task.wait(0.1)
        sectionRemotes()
        render()
        task.wait(0.1)
        sectionScene()
        render()
        task.wait(0.1)
        sectionUI()
        render()
    end)
    if not ok then
        add("ERR: " .. tostring(err))
        render()
    end
    scanning = false
end

-- lightweight monitor: attrs + mobs/missionobjects/ws direct children + PlayerGui names
local monRunning = false
local monLog = {}
local monStart = 0
local lastSig = nil

local function namesOf(parent)
    if not parent then return "" end
    local names = {}
    for _, c in ipairs(parent:GetChildren()) do names[#names + 1] = c.Name end
    table.sort(names)
    return table.concat(names, ",")
end

local function signature()
    local sig = {}
    sig[1] = "wsattr:" .. tostring(collectAttrs(WS) or "")
    local char = LP.Character
    sig[2] = "char:" .. tostring(char and collectAttrs(char) or "")
    sig[3] = "plr:" .. tostring(collectAttrs(LP) or "")
    local mobs = WS:FindFirstChild("Mobs")
    sig[4] = "mobs:" .. namesOf(mobs)
    local mo = WS:FindFirstChild("MissionObjects")
    sig[5] = "mo:" .. namesOf(mo)
    sig[6] = "ws:" .. namesOf(WS)
    local pg = LP:FindFirstChild("PlayerGui")
    sig[7] = "gui:" .. namesOf(pg)
    return table.concat(sig, "|")
end

local function monitorTick()
    if not monRunning or closed then return end
    local ok, sig = pcall(signature)
    if not ok then return end
    if lastSig and sig ~= lastSig then
        local oldP, newP = {}, {}
        for part in string.gmatch(lastSig, "[^|]+") do oldP[#oldP + 1] = part end
        for part in string.gmatch(sig, "[^|]+") do newP[#newP + 1] = part end
        for i = 1, math.max(#oldP, #newP) do
            if oldP[i] ~= newP[i] then
                local t = string.format("%.1fs", os.clock() - monStart)
                local nv = tostring(newP[i] or oldP[i] or "")
                monLog[#monLog + 1] = t .. " " .. nv:sub(1, 150)
                if #monLog > 8 then table.remove(monLog, 1) end
            end
        end
        local block = { "【MONITOR CHANGES】" }
        for i = 1, #monLog do block[#block + 1] = wrapLine("  " .. monLog[i], 46) end
        monBlock = block
        render()
    end
    lastSig = sig
end

btnPrev.MouseButton1Click:Connect(function()
    if scanning then return end
    page = page - 1
    render()
end)
btnNext.MouseButton1Click:Connect(function()
    if scanning then return end
    page = page + 1
    render()
end)
btnScan.MouseButton1Click:Connect(function()
    task.spawn(rescan)
end)
btnClose.MouseButton1Click:Connect(function()
    closed = true
    monRunning = false
    sg:Destroy()
end)
btnMon.MouseButton1Click:Connect(function()
    monRunning = not monRunning
    if monRunning then
        monStart = os.clock()
        monLog = {}
        monBlock = {}
        lastSig = nil
        btnMon.Text = "STOP"
        task.spawn(function()
            while monRunning and not closed do
                pcall(monitorTick)
                task.wait(1.5)
            end
        end)
    else
        btnMon.Text = "MON"
    end
    render()
end)

render()
task.spawn(rescan)
